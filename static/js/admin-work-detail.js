import { apiRequest, clearSession } from "./api.js?v=20261130-0025";
import { formatDate, statusTone } from "./admin-ui.js";
import { configureStaffArea, hasCapability } from "./staff-area.js?v=20261218-0001";

const page = document.querySelector("#work-detail");
const workId = page.dataset.workId;
const loadingMessage = document.querySelector("#work-detail-loading");
const errorMessage = document.querySelector("#work-detail-error");
const summaryPanel = document.querySelector("#work-panel-summary");
const executionPanel = document.querySelector("#work-panel-execution");
const dataPanel = document.querySelector("#work-panel-data");
const itemsPanel = document.querySelector("#work-panel-items");
const odontogramPanel = document.querySelector("#work-panel-odontogram");
const stagesPanel = document.querySelector("#work-panel-stages");
const contentPanel = document.querySelector("#work-panel-content");
const executionLoading = document.querySelector("#execution-loading");
const executionError = document.querySelector("#execution-error");
const upperToothNumbers = [
    18, 17, 16, 15, 14, 13, 12, 11,
    21, 22, 23, 24, 25, 26, 27, 28,
];
const lowerToothNumbers = [
    48, 47, 46, 45, 44, 43, 42, 41,
    31, 32, 33, 34, 35, 36, 37, 38,
];
let executionNotes = [];
let executionData = null;
let currentUser = null;

document.querySelector("#logout-button").addEventListener("click", () => {
    clearSession();
    window.location.replace("/");
});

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

function formatDateTime(value) {
    if (!value) {
        return "Data indisponível";
    }

    const date = new Date(value);
    if (Number.isNaN(date.getTime())) {
        return "Data indisponível";
    }
    return new Intl.DateTimeFormat("pt-PT", {
        day: "2-digit",
        month: "2-digit",
        year: "numeric",
        hour: "2-digit",
        minute: "2-digit",
        second: "2-digit",
    }).format(date);
}

function selectTab(name) {
    const tabs = {
        summary: document.querySelector("#work-tab-summary"),
        execution: document.querySelector("#work-tab-execution"),
        data: document.querySelector("#work-tab-data"),
        items: document.querySelector("#work-tab-items"),
        odontogram: document.querySelector("#work-tab-odontogram"),
        stages: document.querySelector("#work-tab-stages"),
        content: document.querySelector("#work-tab-content"),
        history: document.querySelector("#work-tab-history"),
    };
    const panels = {
        summary: summaryPanel,
        execution: executionPanel,
        data: dataPanel,
        items: itemsPanel,
        odontogram: odontogramPanel,
        stages: stagesPanel,
        content: contentPanel,
        history: document.querySelector("#work-panel-history"),
    };

    for (const [tabName, tab] of Object.entries(tabs)) {
        const selected = tabName === name;
        tab.classList.toggle("active", selected);
        tab.setAttribute("aria-selected", String(selected));
        panels[tabName].hidden = !selected;
    }
}

function formatPatientDemographics(work) {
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

function formatPatient(work) {
    const demographics = formatPatientDemographics(work);
    return demographics === "Não registado"
        ? work.paciente_nome
        : `${work.paciente_nome} · ${demographics}`;
}

function renderWork(work) {
    const patient = formatPatient(work);
    const demographics = formatPatientDemographics(work);
    const status = document.querySelector("#work-detail-state");
    status.className = `status-pill ${statusTone(work.estado)}`;
    status.textContent = work.estado || "Sem estado";

    setText("#work-detail-title", `Trabalho #${work.id}`);
    setText("#work-detail-type", work.tipo_trabalho_nome || work.natureza);
    setText("#work-detail-patient", work.paciente_nome);
    setText("#work-detail-deadline", formatDate(work.data_limite));
    setText("#work-summary-reference", `Trabalho #${work.id}`);
    setText("#work-detail-client", work.cliente_nome);
    setText("#work-summary-patient", patient);
    setText("#work-detail-nature", work.natureza);
    setText("#work-detail-color", work.cor);
    setText(
        "#work-detail-materials",
        Array.isArray(work.materiais) && work.materiais.length
            ? work.materiais.join(", ")
            : "",
        "Sem materiais registados",
    );
    setText("#work-detail-notes", work.observacoes, "Sem observações");
    setText("#work-detail-consultation", formatDate(work.data_proxima_consulta));
    setText("#work-detail-state-secondary", work.estado || "Sem estado");
    setText("#work-detail-created", formatCreatedDate(work.criado_em));
    setText("#work-data-patient", work.paciente_nome);
    setText("#work-data-demographics", demographics);
    setText("#work-data-client", work.cliente_nome);
    setText("#work-data-doctor", "Não associado a este trabalho");
    setText("#work-data-reference", `#${work.id}`);
    setText("#work-data-created", formatCreatedDate(work.criado_em));
    setText(
        "#work-data-consultation",
        formatDate(work.data_proxima_consulta, "Sem data registada"),
    );
    renderWorkItems(work);
    renderOdontogram(work.dentes);

    loadingMessage.hidden = true;
}

function configureCollaboratorWorkNavigation() {
    const navigation = document.querySelector(".sidebar-nav");
    navigation.setAttribute("aria-label", "Navegação do colaborador");
    navigation.replaceChildren();

    const links = [
        ["Trabalho disponível", "/colaborador/?view=available", "▱"],
        ["Trabalhos realizados", "/colaborador/?view=completed", "✓"],
        ["Notas da equipa", "/colaborador/?view=notes", "≡"],
    ];

    for (const [label, href, iconText] of links) {
        const link = document.createElement("a");
        link.className = "sidebar-link";
        link.href = href;
        if (href.endsWith("view=completed")) {
            link.classList.add("active");
            link.setAttribute("aria-current", "page");
        }

        const icon = document.createElement("span");
        icon.className = "nav-icon collaborator-nav-icon";
        icon.setAttribute("aria-hidden", "true");
        icon.textContent = iconText;

        const text = document.createElement("span");
        text.textContent = label;
        link.append(icon, text);
        navigation.append(link);
    }
}

function renderWorkItems(work) {
    const teeth = Array.isArray(work.dentes) ? work.dentes : [];
    const materials = Array.isArray(work.materiais) ? work.materiais : [];
    const itemCount = teeth.length;
    const materialCount = materials.length;

    document.querySelector("#work-items-summary").textContent =
        `${itemCount} ${itemCount === 1 ? "item" : "itens"} · `
        + `${materialCount} ${materialCount === 1 ? "material" : "materiais"}`;

    const itemList = document.querySelector("#work-items-list");
    itemList.replaceChildren();
    document.querySelector("#work-items-empty").hidden = itemCount > 0;
    teeth.forEach((tooth, index) => {
        const row = document.createElement("li");
        row.className = "work-item-row";

        const number = document.createElement("span");
        number.className = "work-item-number";
        number.textContent = String(index + 1).padStart(2, "0");

        const details = document.createElement("div");
        details.className = "work-item-details";
        const name = document.createElement("strong");
        name.textContent = `${work.natureza || "Item do trabalho"} - dente ${tooth}`;
        const type = document.createElement("small");
        type.textContent = work.tipo_trabalho_nome || "Tipo não registado";
        details.append(name, type);

        const status = document.createElement("span");
        status.className = "work-item-status";
        status.textContent = "Configurado";
        row.append(number, details, status);
        itemList.append(row);
    });

    const materialList = document.querySelector("#work-materials-list");
    materialList.replaceChildren();
    document.querySelector("#work-materials-empty").hidden = materialCount > 0;
    for (const material of materials) {
        const item = document.createElement("li");
        item.className = "work-material-item";

        const icon = document.createElement("span");
        icon.className = "work-material-icon";
        icon.setAttribute("aria-hidden", "true");
        icon.textContent = "⬡";

        const name = document.createElement("strong");
        name.textContent = material;
        item.append(icon, name);
        materialList.append(item);
    }
}

function renderOdontogram(toothNumbers) {
    const validTeeth = new Set([...upperToothNumbers, ...lowerToothNumbers]);
    const selectedTeeth = new Set(
        (Array.isArray(toothNumbers) ? toothNumbers : [])
            .map(Number)
            .filter((number) => validTeeth.has(number)),
    );
    const upperRow = document.querySelector("#work-odontogram-upper");
    const lowerRow = document.querySelector("#work-odontogram-lower");
    upperRow.replaceChildren();
    lowerRow.replaceChildren();

    upperToothNumbers.forEach((number) => {
        upperRow.append(createOdontogramTooth(number, selectedTeeth.has(number)));
    });
    lowerToothNumbers.forEach((number) => {
        lowerRow.append(createOdontogramTooth(number, selectedTeeth.has(number)));
    });

    const count = selectedTeeth.size;
    document.querySelector("#work-odontogram-summary").textContent = count
        ? `${count} ${count === 1 ? "dente selecionado" : "dentes selecionados"}`
        : "Nenhum dente registado neste trabalho.";
}

function createOdontogramTooth(number, selected) {
    const tooth = document.createElement("span");
    tooth.className = `work-odontogram-tooth${selected ? " is-selected" : ""}`;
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

    const label = document.createElement("span");
    label.textContent = String(number);
    tooth.append(shape, label);
    return tooth;
}

function renderExecutionStage(stage, stages, availableTemplates) {
    const panel = document.querySelector("#execution-current-panel");
    const icon = document.querySelector("#execution-current-icon");
    const eyebrow = document.querySelector("#execution-current-eyebrow");
    const currentStageTitle = document.querySelector("#execution-current-title");
    const currentStageCaption = document.querySelector("#execution-current-caption");
    const noStageMessage = document.querySelector("#execution-no-stage");
    const startButton = document.querySelector("#execution-start-stage-button");
    const actionList = document.querySelector("#execution-active-actions");
    const canManageWorks = hasCapability(currentUser, "gerir_trabalhos");
    actionList.replaceChildren();

    if (!stage) {
        const workAlreadyCompleted = isCompletedWork(executionData?.estado_trabalho);
        const hasOpenStages = stages.some((item) => item.ativa && item.estado === "pendente");
        const hasAvailableStages = hasOpenStages || availableTemplates.length > 0;
        const canCreateStage = canManageWorks;
        const canReopen = canManageWorks || currentUser.perfil === "colaborador";
        panel.classList.add("is-empty");
        panel.classList.remove("is-active");
        icon.textContent = workAlreadyCompleted ? "✓" : "+";
        eyebrow.hidden = true;
        startButton.hidden = workAlreadyCompleted && !canReopen;
        startButton.textContent = workAlreadyCompleted ? "Reabrir trabalho" : "Escolher etapa";
        startButton.disabled = workAlreadyCompleted
            ? false
            : !hasAvailableStages && !canCreateStage;
        currentStageTitle.textContent = workAlreadyCompleted
            ? "Trabalho concluído"
            : "Nenhuma etapa ativa";
        currentStageCaption.textContent = workAlreadyCompleted
            ? "As etapas concluídas serão mantidas ao reabrir."
            : "Qualquer etapa pode ser escolhida a seguir.";
        noStageMessage.hidden = workAlreadyCompleted || hasAvailableStages || canCreateStage;
        actionList.hidden = true;
        return;
    }

    panel.classList.add("is-active");
    panel.classList.remove("is-empty");
    icon.textContent = "◷";
    eyebrow.hidden = false;
    eyebrow.textContent = "ÚNICA ETAPA ATIVA";
    startButton.hidden = true;
    currentStageTitle.textContent = stage.nome;
    currentStageCaption.textContent = stage.responsavel || "Sem colaborador associado";
    noStageMessage.hidden = true;

    const isOwner = currentUser.perfil === "colaborador"
        && String(stage.responsavel_id) === String(currentUser.id);
    if (!stage.ativa || (!canManageWorks && !isOwner)) {
        actionList.hidden = true;
        return;
    }

    if (stage.estado === "em_progresso") {
        actionList.append(
            createExecutionAction(
                "Concluir etapa",
                "Deixar o trabalho em aberto",
                "concluir",
                stage,
                "complete",
                "✓",
            ),
            createExecutionAction(
                "Cancelar etapa",
                "Libertar sem concluir",
                "cancelar",
                stage,
                "cancel",
                "+",
            ),
            createExecutionAction(
                "Standby",
                "Suspender com justificação",
                "standby",
                stage,
                "standby",
                "◷",
            ),
        );
    } else if (stage.estado === "standby") {
        actionList.append(
            createExecutionAction(
                "Retomar etapa",
                "Continuar a execução",
                "retomar",
                stage,
                "complete",
                "▶",
            ),
            createExecutionAction(
                "Cancelar etapa",
                "Libertar sem concluir",
                "cancelar",
                stage,
                "cancel",
                "+",
            ),
        );
    }
    actionList.hidden = actionList.childElementCount === 0;
}

function createExecutionAction(label, description, action, stage, tone, iconText) {
    const button = document.createElement("button");
    button.className = `execution-action execution-action-${tone}`;
    button.type = "button";
    button.dataset.stageAction = action;
    button.dataset.stageId = String(stage.id);

    const icon = document.createElement("span");
    icon.className = "execution-action-icon";
    icon.setAttribute("aria-hidden", "true");
    icon.textContent = iconText;

    const copy = document.createElement("span");
    const title = document.createElement("strong");
    title.textContent = label;
    const detail = document.createElement("small");
    detail.textContent = description;
    copy.append(title, detail);
    button.append(icon, copy);
    return button;
}

function stageOverviewState(state) {
    const normalizedState = String(state || "").trim().toLocaleLowerCase("pt-PT");
    if (["concluida", "concluída", "concluído"].includes(normalizedState)) {
        return { label: "Concluída", tone: "completed", marker: "✓" };
    }
    if (["em_progresso", "em processamento", "em execução"].includes(normalizedState)) {
        return { label: "Em execução", tone: "in-progress" };
    }
    if (["standby", "em espera"].includes(normalizedState)) {
        return { label: "Standby", tone: "standby" };
    }
    return { label: "Por fazer", tone: "pending" };
}

function isCompletedWork(state) {
    return ["concluido", "entregue"].includes(
        String(state || "")
            .normalize("NFD")
            .replace(/[\u0300-\u036f]/g, "")
            .toLocaleLowerCase("pt-PT"),
    );
}

function openWorkReopenDialog() {
    document.querySelector("#work-reopen-reason").value = "";
    document.querySelector("#work-reopen-error").hidden = true;
    document.querySelector("#work-reopen-dialog").showModal();
}

async function submitWorkReopen(event) {
    event.preventDefault();
    const dialog = document.querySelector("#work-reopen-dialog");
    const reason = document.querySelector("#work-reopen-reason").value.trim();
    const error = document.querySelector("#work-reopen-error");
    const submit = document.querySelector("#work-reopen-submit");
    if (!reason) {
        error.textContent = "Indica a reparação ou o motivo da reabertura.";
        error.hidden = false;
        return;
    }

    submit.disabled = true;
    error.hidden = true;
    const status = document.querySelector("#execution-action-status");
    status.textContent = "A reabrir trabalho…";
    try {
        const result = await apiRequest(
            `/api/v1/trabalhos/${encodeURIComponent(workId)}/reabrir/`,
            { method: "POST", body: { justificacao: reason } },
        );
        const work = await apiRequest(
            `/api/v1/trabalhos/${encodeURIComponent(workId)}/`,
        );
        renderWork(work);
        dialog.close();
        status.textContent = result.detail || "Trabalho reaberto.";
        await loadExecution();
    } catch (requestError) {
        error.textContent = requestError.message || "Não foi possível reabrir o trabalho.";
        error.hidden = false;
        status.textContent = error.textContent;
    } finally {
        submit.disabled = false;
    }
}

function renderWorkStages(stages) {
    const list = document.querySelector("#work-stages-list");
    const empty = document.querySelector("#work-stages-empty");
    list.replaceChildren();
    empty.hidden = stages.length > 0;

    stages.forEach((stage, index) => {
        const state = stageOverviewState(stage.estado);
        const item = document.createElement("li");
        item.className = "work-stage-row";

        const marker = document.createElement("span");
        marker.className = `work-stage-marker is-${state.tone}`;
        marker.textContent = state.marker || String(index + 1);
        marker.setAttribute("aria-hidden", "true");

        const details = document.createElement("div");
        details.className = "work-stage-details";
        const name = document.createElement("strong");
        name.textContent = stage.nome;
        const status = document.createElement("p");
        status.className = `work-stage-status is-${state.tone}`;
        status.textContent = stage.responsavel
            ? `${state.label} · ${stage.responsavel}`
            : state.label;
        details.append(name, status);
        item.append(marker, details);
        list.append(item);
    });
}

function updateWorkCompletionControl(stages) {
    const control = document.querySelector("#execution-work-completion");
    const button = document.querySelector("#execution-complete-work-button");
    const message = document.querySelector("#execution-work-completion-message");
    const normalize = (value) => String(value || "")
        .normalize("NFD")
        .replace(/[\u0300-\u036f]/g, "")
        .toLocaleLowerCase("pt-PT");
    const billingComplete = stages.some((stage) =>
        normalize(stage.nome).includes("fatur")
        && normalize(stage.estado) === "concluida"
    );
    const activeStagesComplete = stages.every((stage) =>
        !stage.ativa || normalize(stage.estado) === "concluida"
    );
    const workState = normalize(executionData?.estado_trabalho);
    const workAlreadyCompleted = ["concluido", "entregue"].includes(workState);

    control.hidden = !hasCapability(currentUser, "gerir_trabalhos")
        || !billingComplete
        || workAlreadyCompleted;
    button.disabled = !activeStagesComplete;
    message.textContent = activeStagesComplete
        ? "A faturação e todas as etapas ativas estão concluídas."
        : "Conclui as restantes etapas ativas antes de finalizar o trabalho.";
}

async function finalizeWork() {
    const button = document.querySelector("#execution-complete-work-button");
    const status = document.querySelector("#execution-action-status");
    if (button.disabled || !window.confirm(
        "Confirmas a conclusão deste trabalho após a faturação?",
    )) {
        return;
    }

    button.disabled = true;
    status.textContent = "A concluir trabalho…";
    try {
        const result = await apiRequest(
            `/api/v1/trabalhos/${encodeURIComponent(workId)}/concluir/`,
            { method: "POST", body: {} },
        );
        const work = await apiRequest(
            `/api/v1/trabalhos/${encodeURIComponent(workId)}/`,
        );
        renderWork(work);
        status.textContent = result.detail || "Trabalho concluído.";
        await loadExecution();
    } catch (error) {
        status.textContent = error.message || "Não foi possível concluir o trabalho.";
        button.disabled = false;
    }
}

function renderExecutionHistory(history) {
    const list = document.querySelector("#execution-history-list");
    const entries = Array.isArray(history) ? history : [];
    list.replaceChildren();

    document.querySelector("#execution-history-count").textContent =
        `${entries.length} ${entries.length === 1 ? "registo no histórico" : "registos no histórico"}`;

    if (entries.length === 0) {
        const empty = document.createElement("li");
        empty.className = "execution-history-empty";
        empty.textContent = "Ainda não existem etapas anteriores registadas.";
        list.append(empty);
        return;
    }

    for (const entry of entries) {
        const item = document.createElement("li");
        item.className = "execution-history-item";

        const marker = document.createElement("span");
        marker.className = "execution-history-marker";
        marker.setAttribute("aria-hidden", "true");

        const details = document.createElement("div");
        details.className = "execution-history-details";
        const name = document.createElement("strong");
        name.textContent = entry.etapa || "Etapa";
        const meta = document.createElement("p");
        meta.textContent = [
            entry.resultado,
            entry.colaborador,
            formatDateTime(entry.iniciada_em),
        ].filter(Boolean).join(" · ");
        details.append(name, meta);
        if (entry.justificacao) {
            const reason = document.createElement("p");
            reason.className = "execution-history-reason";
            reason.textContent = `Motivo: ${entry.justificacao}`;
            details.append(reason);
        }

        const state = document.createElement("span");
        state.className = `status-pill ${statusTone(entry.resultado)}`;
        state.textContent = entry.resultado || "Registado";
        item.append(marker, details, state);
        list.append(item);
    }
}

function renderWorkHistory(activity) {
    const list = document.querySelector("#work-history-list");
    const entries = Array.isArray(activity) ? activity : [];
    list.replaceChildren();
    document.querySelector("#work-history-count").textContent =
        `${entries.length} ${entries.length === 1 ? "registo" : "registos"} no histórico`;

    if (entries.length === 0) {
        const empty = document.createElement("li");
        empty.className = "work-history-empty";
        empty.textContent = "Ainda não existem atividades registadas neste trabalho.";
        list.append(empty);
        return;
    }

    entries.forEach((entry, index) => {
        const item = document.createElement("li");
        item.className = "work-history-entry";
        const marker = document.createElement("span");
        marker.className = "work-history-marker";
        marker.setAttribute("aria-hidden", "true");

        const details = document.createElement("div");
        details.className = "work-history-details";
        const title = document.createElement("strong");
        title.textContent = entry.titulo || "Atividade registada";
        const meta = document.createElement("p");
        meta.textContent = [
            entry.detalhe,
            entry.autor,
            formatDateTime(entry.data_hora),
        ].filter(Boolean).join(" · ");
        details.append(title, meta);

        item.append(marker, details);
        if (index === entries.length - 1) {
            const current = document.createElement("span");
            current.className = "work-history-current";
            current.textContent = "ATUAL";
            item.append(current);
        }
        list.append(item);
    });
}

function renderExecutionNotes(notes) {
    const list = document.querySelector("#execution-notes-list");
    executionNotes = Array.isArray(notes) ? notes : [];
    list.replaceChildren();
    list.hidden = executionNotes.length === 0;

    for (const note of executionNotes) {
        const item = document.createElement("li");
        item.className = "execution-note-item";
        const meta = document.createElement("p");
        meta.className = "execution-note-meta";
        meta.textContent = [
            note.autor || "Equipa",
            formatDateTime(note.criada_em),
            note.visivel_cliente ? "Partilhada com o cliente" : "Interna",
        ].join(" · ");
        const content = document.createElement("p");
        content.textContent = note.conteudo;
        item.append(meta, content);
        list.append(item);
    }
}

function renderExecutionFiles(files) {
    const list = document.querySelector("#execution-files-list");
    const toggle = document.querySelector("#execution-files-toggle");
    const entries = Array.isArray(files) ? files : [];

    document.querySelector("#execution-files-count").textContent =
        `${entries.length} ${entries.length === 1 ? "ficheiro" : "ficheiros"}`;
    list.replaceChildren();

    if (entries.length === 0) {
        const empty = document.createElement("li");
        empty.textContent = "Ainda não existem ficheiros registados.";
        list.append(empty);
    } else {
        for (const file of entries) {
            const item = document.createElement("li");
            const name = document.createElement("strong");
            name.textContent = file.nome || "Ficheiro";
            const category = document.createElement("span");
            category.textContent = file.categoria || "Documento";
            const download = document.createElement("button");
            download.className = "execution-file-download";
            download.type = "button";
            download.dataset.fileUrl = file.url;
            download.dataset.fileName = file.nome || "ficheiro";
            download.textContent = "Transferir";
            item.append(name, category, download);
            list.append(item);
        }
    }
}

function formatFileSize(size) {
    const bytes = Number(size);
    if (!Number.isFinite(bytes) || bytes < 0) {
        return "Tamanho indisponível";
    }
    if (bytes < 1024) {
        return `${bytes} B`;
    }
    if (bytes < 1024 * 1024) {
        return `${(bytes / 1024).toFixed(1)} KB`;
    }
    return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
}

function renderWorkContent(notes, files) {
    const list = document.querySelector("#work-content-list");
    const entries = [
        ...(Array.isArray(notes) ? notes : []).map((note) => ({
            ...note,
            type: "nota",
            sortDate: new Date(note.criada_em || 0).getTime(),
        })),
        ...(Array.isArray(files) ? files : []).map((file) => ({
            ...file,
            type: "ficheiro",
            sortDate: new Date(file.enviado_em || 0).getTime(),
        })),
    ].sort((first, second) => second.sortDate - first.sortDate);

    list.replaceChildren();
    if (!entries.length) {
        const empty = document.createElement("li");
        empty.className = "work-content-empty";
        empty.textContent = "Ainda não existem notas ou ficheiros neste trabalho.";
        list.append(empty);
        return;
    }

    for (const entry of entries) {
        const item = document.createElement("li");
        item.className = "work-content-item";
        const icon = document.createElement("span");
        icon.className = "work-content-icon";
        icon.setAttribute("aria-hidden", "true");
        icon.textContent = entry.type === "nota" ? "▤" : "▣";

        const details = document.createElement("div");
        details.className = "work-content-details";
        const title = document.createElement(entry.type === "nota" ? "p" : "strong");
        title.className = "work-content-title";
        title.textContent = entry.type === "nota"
            ? entry.conteudo
            : entry.nome || "Ficheiro";
        details.append(title);
        const meta = document.createElement("small");
        meta.textContent = [
            entry.autor || "Equipa",
            formatDateTime(entry.type === "nota" ? entry.criada_em : entry.enviado_em),
            entry.type === "ficheiro"
                ? `${entry.categoria || "Documento"} · ${formatFileSize(entry.tamanho_bytes)}`
                : "",
        ].filter(Boolean).join(" · ");
        details.append(meta);

        const actions = document.createElement("div");
        actions.className = "work-content-item-actions";
        if (entry.type === "ficheiro") {
            const download = document.createElement("button");
            download.className = "work-content-download";
            download.type = "button";
            download.dataset.contentFileUrl = entry.url;
            download.dataset.fileName = entry.nome || "ficheiro";
            download.textContent = "Transferir";
            actions.append(download);
        }

        const visibility = document.createElement("span");
        visibility.className = `work-content-visibility${entry.visivel_cliente ? " is-shared" : ""}`;
        visibility.textContent = entry.visivel_cliente ? "Partilhada" : "Interna";
        const toggle = document.createElement("button");
        toggle.className = "work-content-visibility-toggle";
        toggle.type = "button";
        toggle.dataset.contentVisibility = "true";
        toggle.dataset.newVisibility = String(!entry.visivel_cliente);
        toggle.dataset.contentType = entry.type;
        toggle.dataset.contentId = String(entry.id);
        toggle.textContent = entry.visivel_cliente ? "Tornar interna" : "Partilhar com cliente";
        toggle.setAttribute(
            "aria-label",
            `${entry.visivel_cliente ? "Tornar interna" : "Partilhar com cliente"}: ${title.textContent}`,
        );
        actions.append(visibility, toggle);
        if (entry.type === "ficheiro") {
            const remove = document.createElement("button");
            remove.className = "work-content-delete";
            remove.type = "button";
            remove.dataset.contentDelete = "true";
            remove.dataset.contentId = String(entry.id);
            remove.dataset.fileName = entry.nome || "ficheiro";
            remove.textContent = "Eliminar";
            remove.setAttribute("aria-label", `Eliminar documento: ${entry.nome || "ficheiro"}`);
            actions.append(remove);
        }
        item.append(icon, details, actions);
        list.append(item);
    }
}

async function loadExecution() {
    try {
        const execution = await apiRequest(
            `/api/v1/trabalhos/${encodeURIComponent(workId)}/execucao/`,
        );
        executionData = execution;
        const stages = Array.isArray(execution.etapas) ? execution.etapas : [];
        const availableTemplates = Array.isArray(execution.etapas_modelo_disponiveis)
            ? execution.etapas_modelo_disponiveis
            : [];
        renderExecutionStage(execution.etapa_atual, stages, availableTemplates);
        updateWorkCompletionControl(stages);
        renderWorkStages(stages);
        renderExecutionHistory(execution.historico);
        renderWorkHistory(execution.atividade);
        renderExecutionNotes(execution.notas);
        renderExecutionFiles(execution.ficheiros);
        renderWorkContent(execution.notas, execution.ficheiros);
        executionError.hidden = true;
        document.querySelector("#work-stages-error").hidden = true;
    } catch (error) {
        const message = error.message || "Não foi possível carregar os dados de execução.";
        executionError.textContent = message;
        executionError.hidden = false;
        document.querySelector("#work-stages-error").textContent = message;
        document.querySelector("#work-stages-error").hidden = false;
    } finally {
        executionLoading.hidden = true;
    }
}

function openExecutionDialog(action, stage) {
    const dialog = document.querySelector("#execution-action-dialog");
    const eyebrow = document.querySelector("#execution-dialog-eyebrow");
    const title = document.querySelector("#execution-dialog-title");
    const description = document.querySelector("#execution-dialog-description");
    const justificationField = document.querySelector("#execution-justification-field");
    const startFields = document.querySelector("#execution-start-fields");
    const startStage = document.querySelector("#execution-start-stage");
    const customNameField = document.querySelector("#execution-start-custom-name-field");
    const customName = document.querySelector("#execution-start-custom-name");
    const startCollaboratorField = document.querySelector("#execution-start-collaborator-field");
    const startCollaborator = document.querySelector("#execution-start-collaborator");
    const nextFields = document.querySelector("#execution-next-fields");
    const nextStage = document.querySelector("#execution-next-stage");
    const nextCollaboratorField = document.querySelector(
        "#execution-next-collaborator-field",
    );
    const nextCollaborator = document.querySelector("#execution-next-collaborator");
    const nextStageRequired = document.querySelector("[data-next-stage-required]");
    const submit = document.querySelector("#execution-dialog-submit");
    const error = document.querySelector("#execution-dialog-error");

    dialog.dataset.action = action;
    dialog.dataset.stageId = stage ? String(stage.id) : "";
    error.hidden = true;
    startFields.hidden = action !== "iniciar";
    justificationField.hidden = action !== "standby";
    nextFields.hidden = action !== "concluir";
    nextStage.required = false;
    nextStageRequired.hidden = true;
    nextCollaboratorField.hidden = true;
    document.querySelector("#execution-justification").value = "";
    eyebrow.hidden = !["iniciar", "concluir"].includes(action);

    if (action === "iniciar") {
        eyebrow.textContent = "NOVA ETAPA";
        title.textContent = "Escolher etapa";
        description.textContent =
            "Não existe uma ordem obrigatória. Apenas uma etapa pode estar ativa.";
        submit.textContent = hasCapability(currentUser, "gerir_trabalhos")
            ? "Atribuir e iniciar"
            : "Assumir e iniciar";

        startStage.replaceChildren();
        const placeholder = document.createElement("option");
        placeholder.value = "";
        placeholder.textContent = "Seleciona uma etapa";
        startStage.append(placeholder);
        for (const candidate of executionData.etapas) {
            if (!candidate.ativa || candidate.estado !== "pendente") {
                continue;
            }
            const option = document.createElement("option");
            option.value = `etapa:${candidate.id}`;
            option.textContent = candidate.nome;
            startStage.append(option);
        }
        for (const template of executionData.etapas_modelo_disponiveis || []) {
            const option = document.createElement("option");
            option.value = `template:${template.id}`;
            option.textContent = template.nome;
            startStage.append(option);
        }
        if (hasCapability(currentUser, "gerir_trabalhos")) {
            const customOption = document.createElement("option");
            customOption.value = "custom";
            customOption.textContent = "Criar etapa específica para este trabalho…";
            startStage.append(customOption);
            if (startStage.options.length === 2) {
                startStage.value = "custom";
            }
        }
        customName.value = "";
        customNameField.hidden = startStage.value !== "custom";

        startCollaborator.replaceChildren();
        const collaboratorPlaceholder = document.createElement("option");
        collaboratorPlaceholder.value = "";
        collaboratorPlaceholder.textContent = "Seleciona um colaborador";
        startCollaborator.append(collaboratorPlaceholder);
        for (const collaborator of executionData.colaboradores || []) {
            const option = document.createElement("option");
            option.value = String(collaborator.id);
            option.textContent = collaborator.nome;
            startCollaborator.append(option);
        }
        startCollaborator.value = "";
        startCollaboratorField.hidden = !hasCapability(currentUser, "gerir_trabalhos");
    } else if (action === "standby") {
        title.textContent = "Colocar etapa em standby";
        description.textContent = `Indica porque "${stage.nome}" vai ficar suspensa.`;
        submit.textContent = "Guardar standby";
    } else if (action === "concluir") {
        eyebrow.textContent = "ETAPA CONCLUÍDA";
        title.textContent = "Indicar próxima etapa";
        description.textContent =
            "Define o próximo passo e atribui um colaborador apenas se necessário.";

        nextStage.replaceChildren();
        const nextStages = [];
        for (const candidate of executionData.etapas) {
            if (
                candidate.id === stage.id
                || !candidate.ativa
                || candidate.estado !== "pendente"
            ) {
                continue;
            }
            nextStages.push(candidate);
            const option = document.createElement("option");
            option.value = String(candidate.id);
            option.textContent = candidate.nome;
            nextStage.append(option);
        }
        const stagePlaceholder = document.createElement("option");
        stagePlaceholder.value = "";
        stagePlaceholder.textContent = nextStages.length
            ? "Selecionar próxima etapa"
            : "Sem outra etapa disponível";
        nextStage.prepend(stagePlaceholder);
        nextStage.required = nextStages.length > 0;
        nextStageRequired.hidden = nextStages.length === 0;
        nextCollaboratorField.hidden = nextStages.length === 0;
        submit.textContent = nextStages.length
            ? "Concluir e encaminhar"
            : "Concluir etapa";

        nextCollaborator.replaceChildren();
        const noCollaborator = document.createElement("option");
        noCollaborator.value = "";
        noCollaborator.textContent = "Deixar por atribuir";
        nextCollaborator.append(noCollaborator);
        for (const collaborator of executionData.colaboradores || []) {
            const option = document.createElement("option");
            option.value = String(collaborator.id);
            option.textContent = collaborator.nome;
            nextCollaborator.append(option);
        }
        nextCollaborator.disabled = false;
        nextCollaborator.value = "";
    } else {
        title.textContent = "Reabrir etapa";
        description.textContent = `"${stage.nome}" ficará aberta e sem responsável.`;
        submit.textContent = "Reabrir etapa";
    }

    dialog.showModal();
}

async function submitStageAction(action, stageId, extra = {}) {
    const status = document.querySelector("#execution-action-status");
    status.textContent = "A atualizar etapa…";
    const body = { acao: action, ...extra };
    if (stageId !== null && stageId !== undefined) {
        body.etapa_id = Number(stageId);
    }
    try {
        const result = await apiRequest(
            `/api/v1/trabalhos/${encodeURIComponent(workId)}/execucao/etapa/`,
            {
                method: "POST",
                body,
            },
        );
        status.textContent = result.detail || "Etapa atualizada.";
        await loadExecution();
    } catch (error) {
        status.textContent = error.message || "Não foi possível atualizar a etapa.";
        throw error;
    }
}

async function handleStageAction(event) {
    const button = event.target.closest("[data-stage-action]");
    if (!button) {
        return;
    }
    const stageId = button.dataset.stageId;
    const stage = executionData.etapas.find((item) => String(item.id) === stageId);
    const action = button.dataset.stageAction;

    if (action === "cancelar") {
        button.disabled = true;
        try {
            await submitStageAction(action, stageId);
        } catch {
            button.disabled = false;
        }
        return;
    }
    if (["concluir", "standby"].includes(action)) {
        openExecutionDialog(action, stage);
        return;
    }
    button.disabled = true;
    try {
        await submitStageAction(action, stageId);
    } catch {
        button.disabled = false;
    }
}

async function submitExecutionDialog(event) {
    event.preventDefault();
    const dialog = document.querySelector("#execution-action-dialog");
    const action = dialog.dataset.action;
    let stageId = dialog.dataset.stageId || null;
    let submitAction = action;
    const submit = document.querySelector("#execution-dialog-submit");
    const error = document.querySelector("#execution-dialog-error");
    const extra = {};

    if (action === "iniciar") {
        const selectedStage = document.querySelector("#execution-start-stage").value;
        if (!selectedStage) {
            error.textContent = "Seleciona uma etapa.";
            error.hidden = false;
            return;
        }
        const [stageType, selectedId] = selectedStage.split(":");
        if (selectedStage === "custom") {
            const customName = document.querySelector("#execution-start-custom-name").value.trim();
            if (!customName) {
                error.textContent = "Indica o nome da etapa específica.";
                error.hidden = false;
                return;
            }
            extra.etapa_nome = customName;
        } else if (stageType === "etapa") {
            stageId = selectedId;
        } else if (stageType === "template") {
            extra.template_etapa_id = Number(selectedId);
        } else {
            error.textContent = "Seleciona uma etapa disponível.";
            error.hidden = false;
            return;
        }
        if (hasCapability(currentUser, "gerir_trabalhos")) {
            const collaboratorId = document.querySelector(
                "#execution-start-collaborator",
            ).value;
            if (!collaboratorId) {
                error.textContent = "Seleciona o colaborador responsável.";
                error.hidden = false;
                return;
            }
            extra.colaborador_id = Number(collaboratorId);
            submitAction = "atribuir";
        } else {
            submitAction = "assumir";
        }
    } else if (action === "standby") {
        const justification = document.querySelector("#execution-justification").value.trim();
        if (!justification) {
            error.textContent = "Indica o motivo para colocar a etapa em standby.";
            error.hidden = false;
            return;
        }
        extra.justificacao = justification;
    } else if (action === "concluir") {
        const nextStageId = document.querySelector("#execution-next-stage").value;
        const nextCollaboratorId = document.querySelector("#execution-next-collaborator").value;
        const nextStage = document.querySelector("#execution-next-stage");
        if (nextStage.required && !nextStageId) {
            error.textContent = "Seleciona a próxima etapa.";
            error.hidden = false;
            return;
        }
        if (nextStageId) {
            extra.etapa_seguinte_id = Number(nextStageId);
            if (nextCollaboratorId) {
                extra.colaborador_seguinte_id = Number(nextCollaboratorId);
            }
        }
    }

    submit.disabled = true;
    error.hidden = true;
    try {
        await submitStageAction(submitAction, stageId, extra);
        dialog.close();
    } catch (requestError) {
        error.textContent = requestError.message || "Não foi possível atualizar a etapa.";
        error.hidden = false;
    } finally {
        submit.disabled = false;
    }
}

async function uploadExecutionPhoto() {
    const input = document.querySelector("#execution-photo-input");
    const status = document.querySelector("#execution-upload-status");
    const file = input.files[0];
    if (!file) {
        return;
    }

    const formData = new FormData();
    formData.append("ficheiro", file);
    status.textContent = "A carregar fotografia…";
    input.disabled = true;
    try {
        const uploaded = await apiRequest(
            `/api/v1/trabalhos/${encodeURIComponent(workId)}/ficheiros/`,
            { method: "POST", body: formData },
        );
        status.textContent = `${uploaded.nome} guardada com sucesso.`;
        await loadExecution();
    } catch (error) {
        status.textContent = error.message || "Não foi possível carregar a fotografia.";
    } finally {
        input.value = "";
        input.disabled = false;
    }
}

async function downloadExecutionFile(event) {
    const button = event.target.closest("[data-file-url]");
    if (!button) {
        return;
    }
    button.disabled = true;
    try {
        const blob = await apiRequest(button.dataset.fileUrl, { responseType: "blob" });
        const url = URL.createObjectURL(blob);
        const anchor = document.createElement("a");
        anchor.href = url;
        anchor.download = button.dataset.fileName || "ficheiro";
        document.body.append(anchor);
        anchor.click();
        anchor.remove();
        window.setTimeout(() => URL.revokeObjectURL(url), 1000);
    } catch (error) {
        document.querySelector("#execution-upload-status").textContent =
            error.message || "Não foi possível transferir o ficheiro.";
    } finally {
        button.disabled = false;
    }
}

async function saveExecutionNote(event) {
    event.preventDefault();
    const input = document.querySelector("#execution-note-input");
    const button = document.querySelector("#execution-note-submit");
    const status = document.querySelector("#execution-note-status");
    const content = input.value.trim();
    if (!content) {
        status.textContent = "Escreve uma nota antes de guardar.";
        return;
    }

    button.disabled = true;
    status.textContent = "A guardar nota…";
    try {
        const note = await apiRequest(
            `/api/v1/trabalhos/${encodeURIComponent(workId)}/execucao/`,
            { method: "POST", body: { conteudo: content } },
        );
        renderExecutionNotes([note, ...executionNotes]);
        input.value = "";
        status.textContent = "Nota guardada. Visível apenas para a equipa.";
    } catch (error) {
        status.textContent = error.message || "Não foi possível guardar a nota.";
    } finally {
        button.disabled = false;
    }
}

async function saveWorkContentNote(event) {
    event.preventDefault();
    const input = document.querySelector("#work-content-note");
    const button = document.querySelector("#work-content-note-submit");
    const status = document.querySelector("#work-content-status");
    const content = input.value.trim();
    if (!content) {
        status.textContent = "Escreve uma nota antes de guardar.";
        return;
    }

    button.disabled = true;
    status.textContent = "A guardar nota…";
    try {
        await apiRequest(
            `/api/v1/trabalhos/${encodeURIComponent(workId)}/execucao/`,
            {
                method: "POST",
                body: {
                    conteudo: content,
                    visivel_cliente: document.querySelector("#work-content-share").checked,
                },
            },
        );
        input.value = "";
        status.textContent = "Nota guardada.";
        await loadExecution();
    } catch (error) {
        status.textContent = error.message || "Não foi possível guardar a nota.";
    } finally {
        button.disabled = false;
    }
}

function updateSelectedFiles() {
    const files = Array.from(document.querySelector("#work-content-file-input").files);
    const selected = document.querySelector("#work-content-selected");
    const uploadButton = document.querySelector("#work-content-upload-button");
    selected.textContent = files.length
        ? files.map((file) => `${file.name} (${formatFileSize(file.size)})`).join(" · ")
        : "";
    uploadButton.disabled = files.length === 0;
}

async function uploadWorkContentFiles() {
    const input = document.querySelector("#work-content-file-input");
    const button = document.querySelector("#work-content-upload-button");
    const status = document.querySelector("#work-content-status");
    const files = Array.from(input.files);
    if (!files.length) {
        status.textContent = "Seleciona pelo menos um ficheiro.";
        return;
    }
    const totalSize = files.reduce((total, file) => total + file.size, 0);
    if (files.some((file) => file.size > 25 * 1024 * 1024)) {
        status.textContent = "Cada ficheiro pode ter no máximo 25 MB.";
        return;
    }
    if (totalSize > 50 * 1024 * 1024) {
        status.textContent = "O total selecionado não pode exceder 50 MB.";
        return;
    }

    button.disabled = true;
    const shareWithClient = document.querySelector("#work-content-share").checked;
    let uploadedCount = 0;
    const errors = [];
    for (const file of files) {
        const formData = new FormData();
        formData.append("ficheiro", file);
        formData.append("visivel_cliente", String(shareWithClient));
        status.textContent = `A enviar ${file.name}…`;
        try {
            await apiRequest(
                `/api/v1/trabalhos/${encodeURIComponent(workId)}/ficheiros/`,
                { method: "POST", body: formData },
            );
            uploadedCount += 1;
        } catch (error) {
            errors.push(`${file.name}: ${error.message || "falha no envio"}`);
        }
    }

    if (uploadedCount) {
        input.value = "";
        updateSelectedFiles();
        await loadExecution();
    }
    status.textContent = errors.length
        ? `${uploadedCount} enviado(s). ${errors.join(" · ")}`
        : `${uploadedCount} ${uploadedCount === 1 ? "ficheiro enviado" : "ficheiros enviados"} com sucesso.`;
    button.disabled = false;
}

async function handleWorkContentAction(event) {
    const download = event.target.closest("[data-content-file-url]");
    if (download) {
        download.disabled = true;
        try {
            const blob = await apiRequest(download.dataset.contentFileUrl, { responseType: "blob" });
            const url = URL.createObjectURL(blob);
            const anchor = document.createElement("a");
            anchor.href = url;
            anchor.download = download.dataset.fileName || "ficheiro";
            document.body.append(anchor);
            anchor.click();
            anchor.remove();
            window.setTimeout(() => URL.revokeObjectURL(url), 1000);
        } catch (error) {
            document.querySelector("#work-content-status").textContent =
                error.message || "Não foi possível transferir o ficheiro.";
        } finally {
            download.disabled = false;
        }
        return;
    }

    const remove = event.target.closest("[data-content-delete]");
    if (remove) {
        const fileName = remove.dataset.fileName || "este documento";
        if (!window.confirm(`Eliminar "${fileName}"? O documento deixará de estar disponível.`)) {
            return;
        }
        remove.disabled = true;
        const status = document.querySelector("#work-content-status");
        try {
            await apiRequest(
                `/api/v1/trabalhos/${encodeURIComponent(workId)}/ficheiros/`
                    + `${encodeURIComponent(remove.dataset.contentId)}/`,
                { method: "DELETE" },
            );
            status.textContent = "Documento eliminado.";
            await loadExecution();
        } catch (error) {
            status.textContent = error.message || "Não foi possível eliminar o documento.";
        } finally {
            remove.disabled = false;
        }
        return;
    }

    const toggle = event.target.closest("[data-content-visibility]");
    if (!toggle) {
        return;
    }
    toggle.disabled = true;
    const status = document.querySelector("#work-content-status");
    try {
        await apiRequest(
            `/api/v1/trabalhos/${encodeURIComponent(workId)}/conteudo/`
                + `${encodeURIComponent(toggle.dataset.contentType)}/`
                + `${encodeURIComponent(toggle.dataset.contentId)}/visibilidade/`,
            {
                method: "PATCH",
                body: {
                    visivel_cliente: toggle.dataset.newVisibility === "true",
                },
            },
        );
        status.textContent = "Visibilidade atualizada.";
        await loadExecution();
    } catch (error) {
        status.textContent = error.message || "Não foi possível alterar a visibilidade.";
    } finally {
        toggle.disabled = false;
    }
}

async function loadWork() {
    try {
        const user = await apiRequest("/api/v1/auth/me/");
        if (!["administrador", "colaborador"].includes(user.perfil)) {
            clearSession();
            window.location.replace("/");
            return;
        }

        currentUser = user;
        configureStaffArea(user);
        if (user.perfil === "colaborador") {
            const backLink = document.querySelector("#work-detail-back");
            backLink.href = "/colaborador/?view=completed";
            backLink.querySelector("#work-detail-back-label").textContent =
                "Voltar aos trabalhos realizados";
            configureCollaboratorWorkNavigation();
        }
        document.body.classList.add("work-detail-role-ready");
        document.querySelector("#sidebar-email").textContent = user.email;

        const work = await apiRequest(
            `/api/v1/trabalhos/${encodeURIComponent(workId)}/`,
        );
        renderWork(work);
        await loadExecution();
    } catch (error) {
        loadingMessage.hidden = true;
        errorMessage.textContent = error.message || "Não foi possível carregar este trabalho.";
        errorMessage.hidden = false;
    }
}

document.querySelector("#work-tab-summary").addEventListener("click", () => selectTab("summary"));
document.querySelector("#work-tab-execution").addEventListener("click", () => selectTab("execution"));
document.querySelector("#work-tab-data").addEventListener("click", () => selectTab("data"));
document.querySelector("#work-tab-items").addEventListener("click", () => selectTab("items"));
document.querySelector("#work-tab-odontogram").addEventListener("click", () => selectTab("odontogram"));
document.querySelector("#work-tab-stages").addEventListener("click", () => selectTab("stages"));
document.querySelector("#work-tab-content").addEventListener("click", () => selectTab("content"));
document.querySelector("#work-tab-history").addEventListener("click", () => selectTab("history"));
document.querySelector("#execution-note-form").addEventListener("submit", saveExecutionNote);
document.querySelector("#work-content-note-form").addEventListener("submit", saveWorkContentNote);
document.querySelector("#work-content-list").addEventListener("click", handleWorkContentAction);
document.querySelector("#work-content-file-button").addEventListener("click", () => {
    document.querySelector("#work-content-file-input").click();
});
document.querySelector("#work-content-file-input").addEventListener("change", updateSelectedFiles);
document.querySelector("#work-content-upload-button").addEventListener("click", uploadWorkContentFiles);
document.querySelector("#execution-active-actions").addEventListener("click", handleStageAction);
document.querySelector("#execution-complete-work-button").addEventListener(
    "click",
    finalizeWork,
);
document.querySelector("#execution-start-stage-button").addEventListener("click", () => {
    if (isCompletedWork(executionData?.estado_trabalho)) {
        openWorkReopenDialog();
    } else {
        openExecutionDialog("iniciar", null);
    }
});
document.querySelector("#work-reopen-form").addEventListener("submit", submitWorkReopen);
document.querySelector("#work-reopen-cancel").addEventListener("click", () => {
    document.querySelector("#work-reopen-dialog").close();
});
document.querySelector("#execution-start-stage").addEventListener("change", (event) => {
    const customNameField = document.querySelector("#execution-start-custom-name-field");
    customNameField.hidden = event.target.value !== "custom";
});
document.querySelector("#execution-action-form").addEventListener("submit", submitExecutionDialog);
document.querySelector("#execution-dialog-cancel").addEventListener("click", () => {
    document.querySelector("#execution-action-dialog").close();
});
document.querySelector("#execution-next-stage").addEventListener("change", (event) => {
    if (!event.currentTarget.value) {
        document.querySelector("#execution-next-collaborator").value = "";
    }
});
document.querySelector("#execution-photo-button").addEventListener("click", () => {
    document.querySelector("#execution-photo-input").click();
});
document.querySelector("#execution-photo-input").addEventListener("change", uploadExecutionPhoto);
document.querySelector("#execution-files-list").addEventListener("click", downloadExecutionFile);
document.querySelector("#execution-files-toggle").addEventListener("click", (event) => {
    const toggle = event.currentTarget;
    const expanded = toggle.getAttribute("aria-expanded") === "true";
    toggle.setAttribute("aria-expanded", String(!expanded));
    document.querySelector("#execution-files-list").hidden = expanded;
});

loadWork();
