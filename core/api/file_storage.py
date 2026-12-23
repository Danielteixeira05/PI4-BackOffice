from contextlib import contextmanager
import os
import uuid

from django.core.files.storage import default_storage
from django.db import DatabaseError, transaction
from django.utils import timezone
from rest_framework.exceptions import ValidationError

from core.models import Ficheiro


MAX_WORK_FILE_SIZE = 25 * 1024 * 1024
MAX_WORK_FILES_TOTAL_SIZE = 50 * 1024 * 1024
MAX_WORK_FILES_PER_UPLOAD = 5

WORK_FILE_TYPES = {
    ".jpg": ("image/jpeg", "fotografia", lambda data: data.startswith(b"\xff\xd8\xff")),
    ".jpeg": ("image/jpeg", "fotografia", lambda data: data.startswith(b"\xff\xd8\xff")),
    ".png": ("image/png", "fotografia", lambda data: data.startswith(b"\x89PNG\r\n\x1a\n")),
    ".gif": ("image/gif", "fotografia", lambda data: data.startswith((b"GIF87a", b"GIF89a"))),
    ".webp": (
        "image/webp",
        "fotografia",
        lambda data: data.startswith(b"RIFF") and data[8:12] == b"WEBP",
    ),
    ".pdf": (
        "application/pdf",
        "documento",
        lambda data: data.startswith(b"%PDF-"),
    ),
    ".stl": ("model/stl", "documento", None),
    ".obj": ("model/obj", "documento", None),
    ".ply": ("application/octet-stream", "documento", None),
    ".3mf": ("model/3mf", "documento", None),
}


def validate_work_file(uploaded_file):
    if uploaded_file.size > MAX_WORK_FILE_SIZE:
        raise ValidationError({"ficheiro": "O ficheiro não pode exceder 25 MB."})

    original_name = (
        str(uploaded_file.name or "").replace("\\", "/").rsplit("/", 1)[-1].strip()
    )
    if not original_name:
        raise ValidationError({"ficheiro": "O ficheiro tem de ter um nome válido."})

    extension = os.path.splitext(original_name)[1].lower()
    file_type = WORK_FILE_TYPES.get(extension)
    if file_type is None:
        raise ValidationError(
            {
                "ficheiro": (
                    "Usa uma imagem JPG, PNG, GIF ou WebP, um PDF, "
                    "ou um ficheiro STL, OBJ, PLY ou 3MF."
                )
            }
        )

    mime_type, category, signature_check = file_type
    if signature_check is not None:
        signature = uploaded_file.read(12)
        uploaded_file.seek(0)
        if not signature_check(signature):
            raise ValidationError(
                {"ficheiro": "O conteúdo não corresponde ao formato selecionado."}
            )

    return original_name[:255], extension, mime_type, category


def store_work_file(uploaded_file, work, user, *, visivel_cliente=False):
    original_name, extension, mime_type, category = validate_work_file(uploaded_file)
    storage_key = f"trabalhos/{work.pk}/{uuid.uuid4().hex}{extension}"
    saved_key = default_storage.save(storage_key, uploaded_file)
    try:
        with transaction.atomic():
            return Ficheiro.objects.create(
                trabalho=work,
                enviado_por=user,
                nome_original=original_name,
                chave_armazenamento=saved_key,
                tipo_mime=mime_type,
                categoria=category,
                tamanho_bytes=uploaded_file.size,
                visivel_cliente=visivel_cliente,
                enviado_em=timezone.now(),
            )
    except DatabaseError:
        default_storage.delete(saved_key)
        raise


@contextmanager
def cleanup_work_files_on_error():
    saved_keys = []
    try:
        yield saved_keys
    except (DatabaseError, OSError, ValidationError):
        for saved_key in saved_keys:
            default_storage.delete(saved_key)
        raise
