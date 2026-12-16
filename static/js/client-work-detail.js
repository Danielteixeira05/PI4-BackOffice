import { apiRequest } from "./api.js";
import { formatDate, statusTone } from "./admin-ui.js";

const page = document.querySelector("#client-work-detail");
const workId = page.dataset.workId;
const loading = document.querySelector("#client-work-loading");
const errorMessage = document.querySelector("#client-work-error");
const content = document.querySelector("#client-work-content");
const upperToothNumbers = [
    18, 17, 16, 15, 14, 13, 12, 11,
    21, 22, 23, 24, 25, 26, 27, 28,
];
const lowerToothNumbers = [
    48, 47, 46, 45, 44, 43, 42, 41,
    31, 32, 33, 34, 35, 36, 37, 38,
];

document.querySelector(".work-detail-tabs").addEventListener("click", (event) => {
    const tab = event.target.closest("[data-work-tab]");
    if (tab) {
        selectTab(tab.dataset.workTab);
    }
});

function makeElement(tag, className = "", text) {
    const element = document.createElement(tag);
    if (className) {
        element.className = className;
    }
    if (text !== undefined) {
        element.textContent = text;
    }
    return element;
}

function setText(selector, value, fallback = "—") {
    document.querySelector(selector).textContent = value || fallback;
}

function formatCreatedDate(value) {
    if (!value) {
        return "—";
    }
    const date = new Date(value);
    if (Number.isNaN(date.getTime())) {
        return "Data indisponível";
    }
    return new Intl.DateTimeFormat("pt-PT", {
        day: "2-digit",
        month: "short",
        year: "numeric",
    }).format(date);
}

function workReference(work) {
    const date = work.criado_em ? new Date(work.criado_em) : null;
    const year = date && !Number.isNaN(date.getTime()) ? date.getFullYear() : null;
    return year
        ? `#PT-${year}-${work.encomenda || work.id}`
        : `#PT-${work.encomenda || work.id}`;
}

function selectedDoctor(observations) {
    const prefix = "Médico responsável indicado:";
    const line = (observations || "").split(/\r?\n/).find((item) =>
        item.toLocaleLowerCase("pt-PT").startsWith(prefix.toLocaleLowerCase("pt-PT")),
    );
    return line ? line.slice(prefix.length).trim() : "";
}

function patientDemographics(work) {
    const details = [];
    if (work.paciente_idade !== null && work.paciente_idade !== undefined) {
        details.push(`${work.paciente_idade} ${work.paciente_idade === 1 ? "ano" : "anos"}`);
    }
    if (work.paciente_sexo) {
        details.push({
            M: "Masculino",
            F: "Feminino",
            outro: "Outro",
        }[work.paciente_sexo] || work.paciente_sexo);
    }
    return details.join(" · ") || "Não registado";
}

function selectTab(name) {
    document.querySelectorAll("[data-work-tab]").forEach((tab) => {
        const selected = tab.dataset.workTab === name;
        tab.classList.toggle("active", selected);
        tab.setAttribute("aria-selected", String(selected));
        document.querySelector(`#client-work-panel-${tab.dataset.workTab}`).hidden = !selected;
    });
}

function renderWork(work) {
    const state = document.querySelector("#client-work-state");
    state.className = `status-pill ${statusTone(work.estado)}`;
    state.textContent = work.estado || "Sem estado";

    setText("#client-work-title", work.tipo_trabalho_nome || work.natureza, "Trabalho");
    setText(
        "#client-work-subtitle",
        [work.cliente_nome, work.paciente_nome].filter(Boolean).join(" · "),
        "Dados do pedido",
    );
    setText("#client-work-reference", workReference(work));
    setText("#client-work-production-state", work.estado);
    setText("#client-work-patient", work.paciente_nome, "Paciente por identificar");
    setText("#client-work-demographics", patientDemographics(work));
    setText("#client-work-client", work.cliente_nome);
    setText("#client-work-doctor", selectedDoctor(work.observacoes), "Não indicado");
    setText("#client-work-nature", work.natureza);
    setText("#client-work-color", work.cor, "Não especificada");
    setText("#client-work-created", formatCreatedDate(work.criado_em));
    setText("#client-work-observations", work.observacoes, "Sem observações");
    setText(
        "#client-work-consultation",
        formatDate(work.data_proxima_consulta, "Sem data registada"),
    );
    renderItems(work);
    renderOdontogram(work.dentes);
}

function renderItems(work) {
    const teeth = Array.isArray(work.dentes) ? work.dentes : [];
    const materials = Array.isArray(work.materiais) ? work.materiais : [];
    const itemList = document.querySelector("#client-work-items-list");
    const materialList = document.querySelector("#client-work-materials-list");

    document.querySelector("#client-work-items-summary").textContent =
        `${teeth.length} ${teeth.length === 1 ? "item" : "itens"} · `
        + `${materials.length} ${materials.length === 1 ? "material" : "materiais"}`;
    itemList.replaceChildren();
    document.querySelector("#client-work-items-empty").hidden = teeth.length > 0;
    teeth.forEach((tooth, index) => {
        const row = makeElement("li", "work-item-row");
        const number = makeElement("span", "work-item-number", String(index + 1).padStart(2, "0"));
        const details = makeElement("div", "work-item-details");
        details.append(
            makeElement("strong", "", `${work.natureza || "Item do trabalho"} - dente ${tooth}`),
            makeElement("small", "", work.tipo_trabalho_nome || "Tipo não registado"),
        );
        row.append(
            number,
            details,
            makeElement("span", "work-item-status", "Registado"),
        );
        itemList.append(row);
    });

    materialList.replaceChildren();
    document.querySelector("#client-work-materials-empty").hidden = materials.length > 0;
    materials.forEach((material) => {
        const item = makeElement("li", "work-material-item");
        item.append(
            makeElement("span", "work-material-icon", "⬡"),
            makeElement("strong", "", material),
        );
        materialList.append(item);
    });
}

function renderOdontogram(toothNumbers) {
    const validTeeth = new Set([...upperToothNumbers, ...lowerToothNumbers]);
    const selectedTeeth = new Set(
        (Array.isArray(toothNumbers) ? toothNumbers : [])
            .map(Number)
            .filter((number) => validTeeth.has(number)),
    );
    const upperRow = document.querySelector("#client-work-odontogram-upper");
    const lowerRow = document.querySelector("#client-work-odontogram-lower");
    upperRow.replaceChildren();
    lowerRow.replaceChildren();

    upperToothNumbers.forEach((number) => {
        upperRow.append(createOdontogramTooth(number, selectedTeeth.has(number)));
    });
    lowerToothNumbers.forEach((number) => {
        lowerRow.append(createOdontogramTooth(number, selectedTeeth.has(number)));
    });

    const count = selectedTeeth.size;
    document.querySelector("#client-work-odontogram-summary").textContent = count
        ? `${count} ${count === 1 ? "dente selecionado" : "dentes selecionados"}`
        : "Nenhum dente registado neste trabalho.";
}

function createOdontogramTooth(number, selected) {
    const tooth = makeElement("span", `work-odontogram-tooth${selected ? " is-selected" : ""}`);
    tooth.setAttribute("role", "listitem");
    tooth.setAttribute(
        "aria-label",
        selected ? `Dente ${number}, selecionado` : `Dente ${number}`,
    );
    const shape = document.createElementNS("http://www.w3.org/2000/svg", "svg");
    shape.setAttribute("viewBox", "0 0 48 54");
    shape.setAttribute("aria-hidden", "true");
    const path = document.createElementNS("http://www.w3.org/2000/svg", "path");
    path.setAttribute(
        "d",
        "M24 4C16 4 9 8 7 15c-2 7 2 12 4 19 2 8 2 15 7 15 3 0 4-8 6-12 2 4 3 12 6 12 5 0 5-7 7-15 2-7 6-12 4-19C39 8 32 4 24 4Z",
    );
    shape.append(path);
    tooth.append(shape, makeElement("span", "", String(number)));
    return tooth;
}

function renderSharedContent(sharedContent) {
    const notes = document.querySelector("#client-work-notes");
    const files = document.querySelector("#client-work-files");
    notes.replaceChildren();
    files.replaceChildren();
    if (sharedContent.notas?.length) {
        sharedContent.notas.forEach((note) => {
            const item = makeElement("article", "client-shared-note");
            item.append(
                makeElement("p", "", note.conteudo),
                makeElement(
                    "small",
                    "",
                    `${note.autor || "Laboratório"} · ${formatDate(note.criada_em?.slice(0, 10), "Data não registada")}`,
                ),
            );
            notes.append(item);
        });
    } else {
        notes.append(makeElement("p", "client-shared-empty", "Ainda não existem notas partilhadas."));
    }

    if (sharedContent.ficheiros?.length) {
        sharedContent.ficheiros.forEach((file) => {
            const item = makeElement("article", "client-shared-file");
            const description = makeElement("div", "client-shared-file-description");
            description.append(
                makeElement("strong", "", file.nome || "Ficheiro"),
                makeElement(
                    "small",
                    "",
                    `${file.categoria || "Documento"} · ${formatDate(file.enviado_em?.slice(0, 10), "Data não registada")}`,
                ),
            );
            const download = makeElement("button", "work-content-download", "Transferir");
            download.type = "button";
            download.addEventListener("click", () => downloadSharedFile(file, download));
            item.append(makeElement("span", "work-content-icon", "▤"), description, download);
            files.append(item);
        });
    } else {
        files.append(makeElement("p", "client-shared-empty", "Ainda não existem ficheiros partilhados."));
    }
}

async function downloadSharedFile(file, button) {
    button.disabled = true;
    try {
        const blob = await apiRequest(file.url, { responseType: "blob" });
        const objectUrl = URL.createObjectURL(blob);
        const link = makeElement("a");
        link.href = objectUrl;
        link.download = file.nome || "ficheiro";
        document.body.append(link);
        link.click();
        link.remove();
        window.setTimeout(() => URL.revokeObjectURL(objectUrl), 1000);
    } catch (error) {
        document.querySelector("#client-work-content-status").textContent =
            error.message || "Não foi possível transferir o ficheiro.";
    } finally {
        button.disabled = false;
    }
}

async function loadWork() {
    try {
        const [work, sharedContent] = await Promise.all([
            apiRequest(`/api/v1/trabalhos/${workId}/`),
            apiRequest(`/api/v1/trabalhos/${workId}/partilhado/`),
        ]);
        renderWork(work);
        renderSharedContent(sharedContent);
        loading.hidden = true;
        content.hidden = false;
    } catch (error) {
        loading.hidden = true;
        errorMessage.textContent = error.message || "Não foi possível carregar este trabalho.";
        errorMessage.hidden = false;
    }
}

loadWork();
