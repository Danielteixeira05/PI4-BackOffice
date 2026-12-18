import { apiRequest, clearSession } from "./api.js";
import { formatDate, statusTone } from "./admin-ui.js";
import { hasCapability } from "./staff-area.js?v=20261210-0001";

const notice = document.querySelector("#staff-notice");
const activeList = document.querySelector("#staff-work-list");
const completedList = document.querySelector("#staff-completed-list");
const notesWorkList = document.querySelector("#staff-notes-work-list");
const activeDetail = document.querySelector("#staff-work-detail");
const notesDetail = document.querySelector("#staff-team-notes");
const portalContent = document.querySelector("#staff-portal-content");
const delegatedPage = document.querySelector("#staff-delegated-page");
const pageTitle = document.querySelector("#staff-page-title");
const portalRefresh = document.querySelector("#staff-refresh");
const portalDocumentTitle = document.title;
let activeDelegatedKey = null;
const pageTitleObserver = new MutationObserver(() => {
    if (delegatedPage.hidden) {
        return;
    }
    const updatedTitle = delegatedPage.querySelector("#page-title")?.textContent?.trim();
    if (!updatedTitle) {
        return;
    }
    pageTitle.textContent = updatedTitle;
    document.title = `${updatedTitle} | Laboratório`;
    const cachedPage = activeDelegatedKey
        ? delegatedPages.get(activeDelegatedKey)
        : null;
    if (cachedPage) {
        cachedPage.title = updatedTitle;
    }
});
pageTitleObserver.observe(delegatedPage, {
    childList: true,
    subtree: true,
    characterData: true,
});
const viewButtons = [...document.querySelectorAll("[data-staff-view-button]")];
const views = [...document.querySelectorAll("[data-staff-view]")];
const capabilityLinks = [...document.querySelectorAll(".staff-capability-link")];

let currentUser;
let activeWorks = [];
let completedWorks = [];
let selectedWorkId = null;
let selectedNotesWorkId = null;
const requestedView = new URLSearchParams(window.location.search).get("view");
const initialRoute = new URLSearchParams(window.location.search).get("route");
let stageDialogWork = null;
let stageDialogExecution = null;
let stageDialogStage = null;
let moduleInstance = 0;
const delegatedPages = new Map();

document.querySelector("#staff-logout").addEventListener("click", () => {
    clearSession();
    window.location.replace("/");
});

portalRefresh.addEventListener("click", loadPortal);

viewButtons.forEach((button) => {
    button.addEventListener("click", () => {
        showPortalView(button.dataset.staffViewButton, true);
    });
});

function showView(name) {
    portalContent.hidden = false;
    delegatedPage.hidden = true;
    portalRefresh.hidden = false;
    document.title = portalDocumentTitle;
    viewButtons.forEach((button) => {
        const selected = button.dataset.staffViewButton === name;
        button.classList.toggle("active", selected);
        button.setAttribute("aria-current", selected ? "page" : "false");
    });
    views.forEach((view) => {
        view.hidden = view.dataset.staffView !== name;
    });
    const titles = {
        available: "Execução e etapas",
        completed: "Trabalhos realizados",
        notes: "Notas da equipa",
    };
    pageTitle.textContent = titles[name];
    setNotice("");
}

function clearPortalViewSelection() {
    viewButtons.forEach((button) => {
        button.classList.remove("active");
        button.setAttribute("aria-current", "false");
    });
}

function getDelegatedRoute(pathname) {
    const routes = [
        [/^\/dashboard\/?$/, "criar_trabalhos"],
        [/^\/trabalhos\/criar\/?$/, "criar_trabalhos"],
        [/^\/trabalhos\/?$/, "gerir_trabalhos"],
        [/^\/trabalhos\/\d+\/?$/, null],
        [/^\/rececao-trabalhos\/?$/, "rececao_trabalhos"],
        [/^\/historico\/?$/, "historico_equipa"],
        [/^\/clientes\/?$/, "gerir_clientes"],
        [/^\/clientes\/criar\/?$/, "gerir_clientes"],
        [/^\/clientes\/\d+\/editar\/?$/, "gerir_clientes"],
        [/^\/colaboradores\/?$/, "gerir_colaboradores"],
        [/^\/colaboradores\/\d+\/editar\/?$/, "gerir_colaboradores"],
        [/^\/aceitar-utilizadores\/?$/, "aceitar_utilizadores"],
        [/^\/notificacoes\/?$/, "gerir_notificacoes"],
        [/^\/permissoes\/?$/, "gerir_administradores"],
        [/^\/configuracao-etapas\/?$/, "configurar_etapas"],
    ];
    const route = routes.find(([pattern]) => pattern.test(pathname));
    return route ? { recognized: true, capability: route[1] } : null;
}

function portalRouteUrl(pageUrl) {
    const portalUrl = new URL("/colaborador/", window.location.origin);
    const route = `${pageUrl.pathname}${pageUrl.search}${pageUrl.hash}`;
    portalUrl.searchParams.set("route", route);
    for (const [key, value] of pageUrl.searchParams) {
        portalUrl.searchParams.set(key, value);
    }
    return portalUrl.href;
}

function setActiveCapabilityLink(pathname) {
    capabilityLinks.forEach((link) => {
        const selected = new URL(link.href, window.location.origin).pathname === pathname;
        link.classList.toggle("active", selected);
        if (selected) {
            link.setAttribute("aria-current", "page");
        } else {
            link.removeAttribute("aria-current");
        }
    });
}

function showDelegatedError(message) {
    const error = document.createElement("p");
    error.className = "portal-notice portal-notice-error";
    error.setAttribute("role", "alert");
    error.textContent = message;
    activeDelegatedKey = null;
    delegatedPage.replaceChildren(error);
    portalContent.hidden = true;
    delegatedPage.hidden = false;
    portalRefresh.hidden = true;
    pageTitle.textContent = "Área não carregada";
    document.title = "Área não carregada | Laboratório";
    clearPortalViewSelection();
    setActiveCapabilityLink("");
}

async function openDelegatedPage(target, updateHistory = true) {
    const pageUrl = new URL(target, window.location.origin);
    const route = getDelegatedRoute(pageUrl.pathname);
    if (pageUrl.origin !== window.location.origin || !route) {
        return false;
    }
    if (route.capability && !hasCapability(currentUser, route.capability)) {
        showDelegatedError("O administrador ainda não autorizou esta área.");
        return false;
    }

    const pageKey = `${pageUrl.pathname}${pageUrl.search}`;
    const cachedPage = delegatedPages.get(pageKey);
    if (cachedPage) {
        delegatedPage.replaceChildren(cachedPage.root);
        activeDelegatedKey = pageKey;
        pageTitle.textContent = cachedPage.title;
        document.title = `${cachedPage.title} | Laboratório`;
        portalContent.hidden = true;
        delegatedPage.hidden = false;
        portalRefresh.hidden = true;
        clearPortalViewSelection();
        setActiveCapabilityLink(pageUrl.pathname);
        if (updateHistory) {
            window.history.pushState(
                { collaboratorRoute: true },
                "",
                portalRouteUrl(pageUrl),
            );
        }
        return true;
    }

    const loading = document.createElement("p");
    loading.className = "portal-notice";
    loading.setAttribute("role", "status");
    loading.textContent = "A carregar área autorizada…";
    delegatedPage.replaceChildren(loading);
    portalContent.hidden = true;
    delegatedPage.hidden = false;
    portalRefresh.hidden = true;
    pageTitle.textContent = "A carregar área autorizada…";

    try {
        const response = await fetch(pageUrl.href, { cache: "no-store" });
        if (!response.ok) {
            throw new Error(`Não foi possível carregar a área (HTTP ${response.status}).`);
        }

        const pageDocument = new DOMParser().parseFromString(
            await response.text(),
            "text/html",
        );
        const sourceContent = pageDocument.querySelector(".dashboard-content");
        if (!sourceContent) {
            throw new Error("A página não disponibilizou o conteúdo esperado.");
        }

        const root = document.importNode(sourceContent, true);
        root.classList.add("collaborator-page-content");
        const title = sourceContent.querySelector("#page-title")?.textContent?.trim()
            || pageDocument.title
            || "Área do colaborador";
        const pageModule = pageDocument.querySelector('script[type="module"][src]');
        const cachedView = { root, title };
        delegatedPages.set(pageKey, cachedView);
        delegatedPage.replaceChildren(root);
        activeDelegatedKey = pageKey;
        pageTitle.textContent = title;
        portalContent.hidden = true;
        delegatedPage.hidden = false;
        portalRefresh.hidden = true;
        clearPortalViewSelection();
        setActiveCapabilityLink(pageUrl.pathname);

        if (pageModule) {
            const moduleUrl = new URL(pageModule.getAttribute("src"), window.location.origin);
            moduleUrl.searchParams.set("collaborator-view", String(++moduleInstance));
            await import(moduleUrl.href);
        }
        cachedView.title = root.querySelector("#page-title")?.textContent?.trim()
            || cachedView.title;
        pageTitle.textContent = cachedView.title;
        document.title = `${cachedView.title} | Laboratório`;
        if (updateHistory) {
            window.history.pushState(
                { collaboratorRoute: true },
                "",
                portalRouteUrl(pageUrl),
            );
        }
        return true;
    } catch (error) {
        delegatedPages.delete(pageKey);
        activeDelegatedKey = null;
        showDelegatedError(error.message || "Não foi possível carregar esta área.");
        return false;
    }
}

function showPortalView(name = "available", updateHistory = true) {
    const view = ["available", "completed", "notes"].includes(name)
        ? name
        : "available";
    showView(view);
    activeDelegatedKey = null;
    setActiveCapabilityLink("");
    if (updateHistory) {
        const url = new URL("/colaborador/", window.location.origin);
        if (view !== "available") {
            url.searchParams.set("view", view);
        }
        window.history.pushState({ collaboratorPortalView: view }, "", url);
    }
}

function navigateCollaboratorPage(target) {
    const pageUrl = new URL(target, window.location.origin);
    if (pageUrl.origin !== window.location.origin) {
        return;
    }
    if (pageUrl.pathname === "/colaborador/") {
        showPortalView(pageUrl.searchParams.get("view") || "available");
        return;
    }
    void openDelegatedPage(pageUrl);
}

window.navigateCollaboratorPage = navigateCollaboratorPage;

document.addEventListener("click", (event) => {
    const anchor = event.target instanceof Element
        ? event.target.closest("a[href]")
        : null;
    if (!(anchor instanceof HTMLAnchorElement)
        || anchor.hasAttribute("download")
        || anchor.target === "_blank") {
        return;
    }

    const target = new URL(anchor.href, window.location.origin);
    if (target.origin !== window.location.origin) {
        return;
    }
    if (target.pathname === "/colaborador/") {
        event.preventDefault();
        showPortalView(target.searchParams.get("view") || "available");
        return;
    }
    if (!getDelegatedRoute(target.pathname)) {
        return;
    }

    event.preventDefault();
    void openDelegatedPage(target);
}, true);

window.addEventListener("popstate", () => {
    const url = new URL(window.location.href);
    const route = url.searchParams.get("route");
    if (url.pathname === "/colaborador/" && route) {
        void openDelegatedPage(route, false);
        return;
    }
    if (url.pathname === "/colaborador/") {
        showPortalView(url.searchParams.get("view") || "available", false);
    }
});

function setNotice(message, isError = false) {
    notice.textContent = message;
    notice.classList.toggle("portal-notice-error", isError);
}

function setText(element, value, fallback = "—") {
    element.textContent = value || fallback;
}

function makeElement(tag, className, text) {
    const element = document.createElement(tag);
    if (className) {
        element.className = className;
    }
    if (text !== undefined) {
        element.textContent = text;
    }
    return element;
}

function initials(name, fallback) {
    const words = (name || fallback || "").trim().split(/\s+/).filter(Boolean);
    return words.slice(0, 2).map((word) => word[0]).join("").toLocaleUpperCase("pt-PT") || "CO";
}

function updateUser(user) {
    const name = user.nome || "Colaborador";
    const avatar = initials(name, user.email);
    setText(document.querySelector("#staff-user-name"), name);
    setText(document.querySelector("#staff-user-email"), user.email);
    setText(document.querySelector("#staff-banner-name"), name);
    document.querySelector("#staff-avatar").textContent = avatar;
    document.querySelector("#staff-avatar-banner").textContent = avatar;
}

function getArray(data) {
    if (Array.isArray(data)) {
        return data;
    }
    return Array.isArray(data?.results) ? data.results : [];
}

function renderWorkList(container, works, selectedId, onSelect, emptyText, hrefForWork = null) {
    container.replaceChildren();
    if (works.length === 0) {
        container.append(makeElement("p", "portal-empty-state", emptyText));
        return;
    }
    for (const work of works) {
        const isLink = typeof hrefForWork === "function";
        const button = makeElement(isLink ? "a" : "button", "staff-work-list-item");
        if (isLink) {
            button.href = hrefForWork(work);
        } else {
            button.type = "button";
            button.setAttribute("aria-pressed", String(work.id === selectedId));
        }
        button.classList.toggle("selected", work.id === selectedId);
        const copy = makeElement("span", "staff-work-list-copy");
        const title = makeElement("strong", "", work.tipo_trabalho_nome || work.natureza || "Trabalho");
        const patient = makeElement("span", "", work.paciente_nome || "Paciente por identificar");
        const metadata = makeElement(
            "small",
            "",
            `#TR ${work.id} · ${work.cliente_nome || "Clínica não indicada"}`,
        );
        copy.append(title, patient, metadata);
        const badge = makeElement("span", `status-pill ${statusTone(work.estado)}`, work.estado || "Sem estado");
        const arrow = makeElement("span", "staff-work-arrow", "›");
        arrow.setAttribute("aria-hidden", "true");
        button.append(copy, badge, arrow);
        if (!isLink) {
            button.addEventListener("click", () => onSelect(work));
        }
        container.append(button);
    }
}

function addSection(parent, title, content) {
    const section = makeElement("section", "staff-detail-section");
    section.append(makeElement("h3", "", title), content);
    parent.append(section);
    return section;
}

function renderKeyValue(label, value) {
    const item = makeElement("div", "staff-detail-field");
    item.append(makeElement("small", "", label), makeElement("strong", "", value || "—"));
    return item;
}

function canManageWorks() {
    return Array.isArray(currentUser?.permissoes)
        && currentUser.permissoes.includes("gerir_trabalhos");
}

function createStageAction(
    label,
    description,
    action,
    work,
    execution,
    stage,
    tone,
    iconText,
) {
    const button = makeElement("button", `execution-action execution-action-${tone}`);
    button.type = "button";
    button.dataset.stageAction = action;

    const icon = makeElement("span", "execution-action-icon", iconText);
    icon.setAttribute("aria-hidden", "true");
    const copy = makeElement("span");
    copy.append(
        makeElement("strong", "", label),
        makeElement("small", "", description),
    );
    button.append(icon, copy);
    button.addEventListener(
        "click",
        () => handleStageAction(work, execution, stage, action, button),
    );
    return button;
}

function renderStageManagement(work, execution, readOnly) {
    const panel = makeElement("section", "panel execution-current-panel");
    const stage = execution.etapa_atual;
    const availableTemplates = execution.etapas_modelo_disponiveis || [];
    const stages = execution.etapas || [];
    const canManage = canManageWorks();
    panel.classList.add(stage ? "is-active" : "is-empty");

    const heading = makeElement("div", "execution-current-heading");
    const icon = makeElement("span", "execution-clock-icon", stage ? "◷" : "+");
    icon.setAttribute("aria-hidden", "true");
    const titleBlock = makeElement("div");
    if (stage) {
        titleBlock.append(
            makeElement("p", "eyebrow", "ÚNICA ETAPA ATIVA"),
            makeElement("h2", "", stage.nome),
            makeElement("p", "", stage.responsavel || "Sem colaborador associado"),
        );
    } else {
        titleBlock.append(
            makeElement("h2", "", "Nenhuma etapa ativa"),
            makeElement("p", "", "Qualquer etapa pode ser escolhida a seguir."),
        );
    }
    heading.append(icon, titleBlock);

    if (!stage) {
        const workIsClosed = isCompletedWork(work.estado || execution.estado_trabalho);
        const hasAvailableStages = stages.some(
            (item) => item.ativa && item.estado === "pendente",
        ) || availableTemplates.length > 0;
        if (workIsClosed && !readOnly) {
            const button = makeElement(
                "button",
                "execution-stage-action is-primary",
                "Reabrir trabalho",
            );
            button.type = "button";
            button.addEventListener("click", () => openStaffReopenDialog(work));
            heading.append(button);
        } else if (hasAvailableStages || canManage) {
            const button = makeElement(
                "button",
                "execution-stage-action is-primary",
                "Escolher etapa",
            );
            button.type = "button";
            button.addEventListener("click", () => openStageDialog("iniciar", work, execution));
            heading.append(button);
        }
        panel.append(heading);
        if (!hasAvailableStages && !canManage && !workIsClosed) {
            const workIsCancelled = work.estado === "Cancelado";
            panel.append(
                makeElement(
                    "p",
                    "execution-empty",
                    workIsClosed
                        ? "O trabalho está concluído e não tem etapas abertas."
                        : workIsCancelled
                            ? "O trabalho está cancelado e não tem etapas abertas."
                            : "Não existem etapas abertas para assumir.",
                ),
            );
        }
        return panel;
    }

    panel.append(heading);
    const isOwner = String(stage.responsavel_id) === String(currentUser.id);
    if (!readOnly && stage.ativa && (canManage || isOwner)) {
        const actions = makeElement("div", "execution-actions");
        if (stage.estado === "em_progresso") {
            actions.append(
                createStageAction(
                    "Concluir etapa",
                    "Deixar o trabalho em aberto",
                    "concluir",
                    work,
                    execution,
                    stage,
                    "complete",
                    "✓",
                ),
                createStageAction(
                    "Cancelar etapa",
                    "Libertar sem concluir",
                    "cancelar",
                    work,
                    execution,
                    stage,
                    "cancel",
                    "+",
                ),
                createStageAction(
                    "Standby",
                    "Suspender com justificação",
                    "standby",
                    work,
                    execution,
                    stage,
                    "standby",
                    "◷",
                ),
            );
        } else if (stage.estado === "standby") {
            actions.append(
                createStageAction(
                    "Retomar etapa",
                    "Continuar a execução",
                    "retomar",
                    work,
                    execution,
                    stage,
                    "complete",
                    "▶",
                ),
                createStageAction(
                    "Cancelar etapa",
                    "Libertar sem concluir",
                    "cancelar",
                    work,
                    execution,
                    stage,
                    "cancel",
                    "+",
                ),
            );
        }
        if (actions.childElementCount) {
            panel.append(actions);
        }
    } else if (!readOnly && stage.ativa) {
        panel.append(
            makeElement(
                "p",
                "execution-empty",
                `Etapa atribuída a ${stage.responsavel || "outro colaborador"}. Apenas o responsável pode atualizá-la.`,
            ),
        );
    }
    return panel;
}

function isCompletedWork(state) {
    return ["concluido", "entregue"].includes(
        String(state || "")
            .normalize("NFD")
            .replace(/[\u0300-\u036f]/g, "")
            .toLocaleLowerCase("pt-PT"),
    );
}

function openStaffReopenDialog(work) {
    const dialog = document.querySelector("#staff-reopen-dialog");
    dialog.dataset.workId = String(work.id);
    document.querySelector("#staff-reopen-reason").value = "";
    document.querySelector("#staff-reopen-error").hidden = true;
    dialog.showModal();
}

async function submitStaffReopen(event) {
    event.preventDefault();
    const dialog = document.querySelector("#staff-reopen-dialog");
    const reason = document.querySelector("#staff-reopen-reason").value.trim();
    const error = document.querySelector("#staff-reopen-error");
    const submit = document.querySelector("#staff-reopen-submit");
    if (!reason) {
        error.textContent = "Indica a reparação ou o motivo da reabertura.";
        error.hidden = false;
        return;
    }

    submit.disabled = true;
    error.hidden = true;
    setNotice("A reabrir trabalho…");
    try {
        const result = await apiRequest(
            `/api/v1/trabalhos/${encodeURIComponent(dialog.dataset.workId)}/reabrir/`,
            { method: "POST", body: { justificacao: reason } },
        );
        dialog.close();
        await loadPortal();
        setNotice(result.detail || "Trabalho reaberto.");
    } catch (requestError) {
        error.textContent = requestError.message || "Não foi possível reabrir o trabalho.";
        error.hidden = false;
        setNotice(error.textContent, true);
    } finally {
        submit.disabled = false;
    }
}

function populateCollaboratorSelect(select, collaborators, placeholder) {
    select.replaceChildren();
    const option = document.createElement("option");
    option.value = "";
    option.textContent = placeholder;
    select.append(option);
    for (const collaborator of collaborators) {
        const collaboratorOption = document.createElement("option");
        collaboratorOption.value = String(collaborator.id);
        collaboratorOption.textContent = String(collaborator.id) === String(currentUser.id)
            ? `${collaborator.nome} · assumir pessoalmente`
            : collaborator.nome;
        select.append(collaboratorOption);
    }
}

function openStageDialog(action, work, execution, stage = null) {
    const dialog = document.querySelector("#staff-stage-dialog");
    const eyebrow = document.querySelector("#staff-stage-dialog-eyebrow");
    const title = document.querySelector("#staff-stage-dialog-title");
    const description = document.querySelector("#staff-stage-dialog-description");
    const startFields = document.querySelector("#staff-stage-start-fields");
    const startSelect = document.querySelector("#staff-stage-start-select");
    const customNameField = document.querySelector("#staff-stage-custom-name-field");
    const startCollaboratorField = document.querySelector(
        "#staff-stage-start-collaborator-field",
    );
    const justificationField = document.querySelector(
        "#staff-stage-justification-field",
    );
    const nextFields = document.querySelector("#staff-stage-next-fields");
    const nextSelect = document.querySelector("#staff-stage-next-select");
    const nextCollaboratorField = document.querySelector(
        "#staff-stage-next-collaborator-field",
    );
    const nextCollaborator = document.querySelector("#staff-stage-next-collaborator");
    const submit = document.querySelector("#staff-stage-dialog-submit");
    const error = document.querySelector("#staff-stage-dialog-error");

    stageDialogWork = work;
    stageDialogExecution = execution;
    stageDialogStage = stage;
    dialog.dataset.action = action;
    error.hidden = true;
    startFields.hidden = action !== "iniciar";
    justificationField.hidden = action !== "standby";
    nextFields.hidden = action !== "concluir";
    nextSelect.required = false;
    nextCollaboratorField.hidden = true;
    document.querySelector("[data-staff-next-required]").hidden = true;
    document.querySelector("#staff-stage-justification").value = "";
    eyebrow.hidden = !["iniciar", "concluir"].includes(action);

    if (action === "iniciar") {
        eyebrow.textContent = "NOVA ETAPA";
        title.textContent = "Escolher etapa";
        description.textContent =
            "Não existe uma ordem obrigatória. Apenas uma etapa pode estar ativa.";
        submit.textContent = canManageWorks() ? "Atribuir e iniciar" : "Assumir e iniciar";

        startSelect.replaceChildren();
        const placeholder = document.createElement("option");
        placeholder.value = "";
        placeholder.textContent = "Seleciona uma etapa";
        startSelect.append(placeholder);
        for (const candidate of execution.etapas || []) {
            if (!candidate.ativa || candidate.estado !== "pendente") {
                continue;
            }
            const option = document.createElement("option");
            option.value = `etapa:${candidate.id}`;
            option.textContent = candidate.nome;
            startSelect.append(option);
        }
        for (const template of execution.etapas_modelo_disponiveis || []) {
            const option = document.createElement("option");
            option.value = `template:${template.id}`;
            option.textContent = template.nome;
            startSelect.append(option);
        }
        if (canManageWorks()) {
            const customOption = document.createElement("option");
            customOption.value = "custom";
            customOption.textContent = "Criar etapa específica para este trabalho…";
            startSelect.append(customOption);
            if (startSelect.options.length === 2) {
                startSelect.value = "custom";
            }
        }
        document.querySelector("#staff-stage-custom-name").value = "";
        customNameField.hidden = startSelect.value !== "custom";
        populateCollaboratorSelect(
            document.querySelector("#staff-stage-start-collaborator"),
            execution.colaboradores || [],
            "Seleciona um colaborador",
        );
        startCollaboratorField.hidden = !canManageWorks();
    } else if (action === "concluir") {
        eyebrow.textContent = "ETAPA CONCLUÍDA";
        title.textContent = "Indicar próxima etapa";
        description.textContent =
            "Define o próximo passo e atribui um colaborador apenas se necessário.";
        submit.textContent = "Concluir etapa";

        nextSelect.replaceChildren();
        const nextStages = (execution.etapas || []).filter(
            (candidate) => candidate.id !== stage.id
                && candidate.ativa
                && candidate.estado === "pendente",
        );
        const placeholder = document.createElement("option");
        placeholder.value = "";
        placeholder.textContent = nextStages.length
            ? "Selecionar próxima etapa"
            : "Sem outra etapa disponível";
        nextSelect.append(placeholder);
        for (const candidate of nextStages) {
            const option = document.createElement("option");
            option.value = String(candidate.id);
            option.textContent = candidate.nome;
            nextSelect.append(option);
        }
        nextSelect.required = nextStages.length > 0;
        document.querySelector("[data-staff-next-required]").hidden =
            nextStages.length === 0;
        nextCollaboratorField.hidden = nextStages.length === 0;
        submit.textContent = nextStages.length
            ? "Concluir e encaminhar"
            : "Concluir etapa";
        populateCollaboratorSelect(
            nextCollaborator,
            execution.colaboradores || [],
            "Deixar por atribuir",
        );
        nextCollaborator.disabled = false;
    } else if (action === "standby") {
        title.textContent = "Colocar etapa em standby";
        description.textContent = `Indica porque "${stage.nome}" vai ficar suspensa.`;
        submit.textContent = "Guardar standby";
    }

    dialog.showModal();
}

function showStageDialogError(message) {
    const error = document.querySelector("#staff-stage-dialog-error");
    error.textContent = message;
    error.hidden = false;
}

async function submitStageDialog(event) {
    event.preventDefault();
    const dialog = document.querySelector("#staff-stage-dialog");
    const action = dialog.dataset.action;
    const submit = document.querySelector("#staff-stage-dialog-submit");
    const error = document.querySelector("#staff-stage-dialog-error");
    const body = {};
    let submitAction = action;

    if (!stageDialogWork || !stageDialogExecution) {
        showStageDialogError("Não foi possível identificar o trabalho selecionado.");
        return;
    }

    if (action === "iniciar") {
        const selectedStage = document.querySelector("#staff-stage-start-select").value;
        if (!selectedStage) {
            showStageDialogError("Seleciona uma etapa.");
            return;
        }
        const [stageType, selectedId] = selectedStage.split(":");
        if (selectedStage === "custom") {
            const customName = document.querySelector("#staff-stage-custom-name").value.trim();
            if (!customName) {
                showStageDialogError("Indica o nome da etapa específica.");
                return;
            }
            body.etapa_nome = customName;
        } else if (stageType === "etapa") {
            body.etapa_id = Number(selectedId);
        } else if (stageType === "template") {
            body.template_etapa_id = Number(selectedId);
        } else {
            showStageDialogError("Seleciona uma etapa disponível.");
            return;
        }

        if (canManageWorks()) {
            const collaboratorId = document.querySelector(
                "#staff-stage-start-collaborator",
            ).value;
            if (!collaboratorId) {
                showStageDialogError("Seleciona o colaborador responsável.");
                return;
            }
            body.colaborador_id = Number(collaboratorId);
            submitAction = "atribuir";
        } else {
            submitAction = "assumir";
        }
    } else if (action === "standby") {
        const justification = document.querySelector(
            "#staff-stage-justification",
        ).value.trim();
        if (!justification) {
            showStageDialogError("Indica o motivo para colocar a etapa em standby.");
            return;
        }
        body.justificacao = justification;
    } else if (action === "concluir") {
        const nextSelect = document.querySelector("#staff-stage-next-select");
        const nextStageId = nextSelect.value;
        const nextCollaboratorId = document.querySelector(
            "#staff-stage-next-collaborator",
        ).value;
        if (nextSelect.required && !nextStageId) {
            showStageDialogError("Seleciona a próxima etapa.");
            return;
        }
        if (nextStageId) {
            body.etapa_seguinte_id = Number(nextStageId);
            if (nextCollaboratorId) {
                body.colaborador_seguinte_id = Number(nextCollaboratorId);
            }
        }
    } else {
        showStageDialogError("A ação da etapa não é válida.");
        return;
    }

    if (stageDialogStage) {
        body.etapa_id = Number(stageDialogStage.id);
    }
    submit.disabled = true;
    error.hidden = true;
    setNotice("A atualizar a etapa…");
    try {
        const result = await submitStageAction(stageDialogWork, {
            acao: submitAction,
            ...body,
        });
        dialog.close();
        await loadPortal();
        setNotice(result.detail || "Etapa atualizada.");
    } catch (requestError) {
        showStageDialogError(
            requestError.message || "Não foi possível atualizar a etapa.",
        );
        setNotice("Não foi possível atualizar a etapa.", true);
    } finally {
        submit.disabled = false;
    }
}

document.querySelector("#staff-stage-form").addEventListener("submit", submitStageDialog);
document.querySelector("#staff-reopen-form").addEventListener("submit", submitStaffReopen);
document.querySelector("#staff-reopen-cancel").addEventListener("click", () => {
    document.querySelector("#staff-reopen-dialog").close();
});
document.querySelector("#staff-stage-dialog-cancel").addEventListener("click", () => {
    document.querySelector("#staff-stage-dialog").close();
});
document.querySelector("#staff-stage-start-select").addEventListener("change", (event) => {
    document.querySelector("#staff-stage-custom-name-field").hidden =
        event.target.value !== "custom";
});
document.querySelector("#staff-stage-next-select").addEventListener("change", () => {
    if (!document.querySelector("#staff-stage-next-select").value) {
        document.querySelector("#staff-stage-next-collaborator").value = "";
    }
});
document.querySelector("#staff-stage-dialog").addEventListener("close", () => {
    stageDialogWork = null;
    stageDialogExecution = null;
    stageDialogStage = null;
});

async function submitStageAction(work, body) {
    return apiRequest(`/api/v1/trabalhos/${work.id}/execucao/etapa/`, {
        method: "POST",
        body,
    });
}

async function handleStageAction(work, execution, stage, action, button) {
    if (action === "concluir" || action === "standby") {
        openStageDialog(action, work, execution, stage);
        return;
    }
    button.disabled = true;
    setNotice("A atualizar a etapa…");
    try {
        const result = await submitStageAction(work, {
            acao: action,
            etapa_id: stage.id,
        });
        await loadPortal();
        setNotice(result.detail || "Etapa atualizada.");
    } catch (error) {
        button.disabled = false;
        setNotice(error.message || "Não foi possível atualizar a etapa.", true);
    }
}

function renderExecution(work, execution, target, readOnly = false) {
    target.replaceChildren();
    const header = makeElement("header", "staff-detail-header");
    const status = makeElement("span", `status-pill ${statusTone(work.estado)}`, work.estado || "Sem estado");
    const reference = makeElement("small", "", `#TR ${work.id}`);
    const title = makeElement("h2", "", work.tipo_trabalho_nome || work.natureza || "Trabalho");
    const subtitle = makeElement("p", "", `${work.natureza || "Natureza não indicada"} · ${work.dentes?.length || 0} dentes`);
    header.append(status, reference, title, subtitle);
    target.append(header);

    const details = makeElement("div", "staff-detail-grid");
    details.append(
        renderKeyValue("PACIENTE", work.paciente_nome),
        renderKeyValue("CLÍNICA", work.cliente_nome),
        renderKeyValue("PRAZO", formatDate(work.data_limite, "Sem prazo")),
        renderKeyValue("PRÓXIMA CONSULTA", formatDate(work.data_proxima_consulta, "Sem data")),
    );
    addSection(target, "Dados do trabalho", details);

    target.append(renderStageManagement(work, execution, readOnly));

    const resources = makeElement("div", "staff-resource-grid");
    resources.append(
        makeResourceCard("Notas internas", (execution.notas || []).filter((note) => !note.visivel_cliente).length),
        makeResourceCard("Ficheiros", (execution.ficheiros || []).length),
        makeResourceCard("Odontograma", (work.dentes || []).length, "dentes"),
    );
    addSection(target, "Recursos do trabalho", resources);

    const history = makeElement("div", "staff-history-list");
    const historyItems = execution.historico || [];
    if (historyItems.length) {
        historyItems.forEach((entry) => {
            const row = makeElement("div", "staff-history-item");
            row.append(
                makeElement("strong", "", entry.etapa),
                makeElement("span", "", `${entry.resultado} · ${entry.colaborador}`),
                makeElement("small", "", formatDate(entry.iniciada_em, "Data não registada")),
            );
            history.append(row);
        });
    } else {
        history.append(makeElement("p", "portal-empty-state", "Ainda não existe histórico de execução."));
    }
    addSection(target, "Histórico de etapas", history);

    const notes = makeElement("div", "staff-note-list");
    const internalNotes = (execution.notas || []).filter((note) => !note.visivel_cliente);
    if (internalNotes.length) {
        internalNotes.forEach((note) => {
            const row = makeElement("article", "staff-note-item");
            row.append(
                makeElement("p", "", note.conteudo),
                makeElement("small", "", `${note.autor} · ${formatDate(note.criada_em?.slice(0, 10), "Data não registada")}`),
            );
            notes.append(row);
        });
    } else {
        notes.append(makeElement("p", "portal-empty-state", "Não existem notas internas para este trabalho."));
    }
    addSection(target, "Notas internas", notes);

    const files = makeElement("div", "staff-file-list");
    const fileItems = execution.ficheiros || [];
    if (fileItems.length) {
        fileItems.forEach((file) => {
            const row = makeElement("div", "staff-file-item");
            row.append(
                makeElement("span", "staff-file-icon", "▤"),
                makeElement("span", "", file.nome),
                makeElement("small", "", file.visivel_cliente ? "Partilhado" : "Interno"),
            );
            files.append(row);
        });
    } else {
        files.append(makeElement("p", "portal-empty-state", "Não existem ficheiros associados."));
    }
    addSection(target, "Ficheiros autorizados", files);
}

function makeResourceCard(label, count, suffix = "") {
    const card = makeElement("div", "staff-resource-card");
    card.append(
        makeElement("span", "staff-resource-icon", label === "Odontograma" ? "◎" : "▤"),
        makeElement("strong", "", label),
        makeElement("small", "", `${count}${suffix ? ` ${suffix}` : ""}`),
    );
    return card;
}

function renderTeamNotes(work, execution, target) {
    target.replaceChildren();
    const heading = makeElement("header", "staff-detail-header");
    heading.append(
        makeElement("span", "portal-kicker", `TRABALHO #${work.id}`),
        makeElement("h2", "", work.tipo_trabalho_nome || work.natureza || "Trabalho"),
        makeElement("p", "", work.paciente_nome || "Paciente por identificar"),
    );
    target.append(heading);
    const notes = makeElement("div", "staff-note-list");
    const internalNotes = (execution.notas || []).filter((note) => !note.visivel_cliente);
    if (internalNotes.length) {
        internalNotes.forEach((note) => {
            const row = makeElement("article", "staff-note-item");
            row.append(
                makeElement("p", "", note.conteudo),
                makeElement("small", "", `${note.autor} · ${formatDate(note.criada_em?.slice(0, 10), "Data não registada")}`),
            );
            notes.append(row);
        });
    } else {
        notes.append(makeElement("p", "portal-empty-state", "Não existem notas internas para este trabalho."));
    }
    addSection(target, "Notas internas", notes);
    const files = makeElement("div", "staff-file-list");
    const internalFiles = (execution.ficheiros || []).filter((file) => !file.visivel_cliente);
    if (internalFiles.length) {
        internalFiles.forEach((file) => files.append(makeElement("p", "staff-file-item", file.nome)));
    } else {
        files.append(makeElement("p", "portal-empty-state", "Não existem ficheiros internos."));
    }
    addSection(target, "Ficheiros internos", files);

    const form = makeElement("form", "staff-note-compose");
    const label = makeElement("label", "", "Adicionar nota interna");
    const textarea = makeElement("textarea", "portal-input");
    textarea.rows = 3;
    textarea.maxLength = 5000;
    textarea.required = true;
    textarea.name = "conteudo";
    label.append(textarea);
    const submit = makeElement("button", "portal-small-button portal-small-button-primary", "Guardar nota");
    submit.type = "submit";
    form.append(label, submit);
    form.addEventListener("submit", async (event) => {
        event.preventDefault();
        const content = textarea.value.trim();
        if (!content) {
            setNotice("Escreve o conteúdo da nota antes de guardar.", true);
            return;
        }
        submit.disabled = true;
        try {
            await apiRequest(`/api/v1/trabalhos/${work.id}/execucao/`, {
                method: "POST",
                body: { conteudo: content, visivel_cliente: false },
            });
            await selectNotesWork(work);
            setNotice("Nota interna guardada.");
        } catch (error) {
            submit.disabled = false;
            setNotice(error.message || "Não foi possível guardar a nota.", true);
        }
    });
    addSection(target, "Nova nota", form);
}

async function selectActiveWork(work, updateList = true) {
    selectedWorkId = work.id;
    if (updateList) {
        renderWorkList(activeList, activeWorks, selectedWorkId, selectActiveWork, "Não existem trabalhos operacionais.");
    }
    activeDetail.replaceChildren(makeElement("p", "portal-empty-state", "A carregar detalhe do trabalho…"));
    try {
        const [detail, execution] = await Promise.all([
            apiRequest(`/api/v1/trabalhos/${work.id}/`),
            apiRequest(`/api/v1/trabalhos/${work.id}/execucao/?include_activity=0`),
        ]);
        renderExecution(detail, execution, activeDetail);
        if (selectedNotesWorkId === work.id) {
            renderWorkList(
                notesWorkList,
                activeWorks,
                selectedNotesWorkId,
                selectNotesWork,
                "Não existem trabalhos operacionais.",
            );
            renderTeamNotes(detail, execution, notesDetail);
        }
    } catch (error) {
        activeDetail.replaceChildren(makeElement("p", "portal-notice-error", error.message || "Não foi possível carregar o trabalho."));
    }
}

async function selectNotesWork(work) {
    selectedNotesWorkId = work.id;
    renderWorkList(
        notesWorkList,
        activeWorks,
        selectedNotesWorkId,
        selectNotesWork,
        "Não existem trabalhos operacionais.",
    );
    notesDetail.replaceChildren(makeElement("p", "portal-empty-state", "A carregar notas…"));
    try {
        const execution = await apiRequest(
            `/api/v1/trabalhos/${work.id}/execucao/?include_activity=0`,
        );
        renderTeamNotes(work, execution, notesDetail);
    } catch (error) {
        notesDetail.replaceChildren(makeElement("p", "portal-notice-error", error.message || "Não foi possível carregar as notas."));
    }
}

async function loadPortal() {
    const refresh = document.querySelector("#staff-refresh");
    refresh.disabled = true;
    setNotice("A carregar trabalhos…");
    try {
        currentUser = await apiRequest("/api/v1/auth/me/");
        if (currentUser.perfil !== "colaborador") {
            const destinations = {
                administrador: "/dashboard/",
                cliente: "/cliente/",
            };
            window.location.replace(destinations[currentUser.perfil] || "/");
            return;
        }
        capabilityLinks.forEach((link) => {
            link.hidden = !hasCapability(currentUser, link.dataset.capability);
        });
        document.querySelector("#staff-work-overview-link").hidden =
            !hasCapability(currentUser, "gerir_trabalhos");
        updateUser(currentUser);
        if (initialRoute) {
            void openDelegatedPage(initialRoute, false);
        }
        const [activeResult, completedResult] = await Promise.all([
            apiRequest("/api/v1/trabalhos/"),
            apiRequest("/api/v1/trabalhos/realizados/"),
        ]);
        activeWorks = getArray(activeResult);
        completedWorks = getArray(completedResult);
        document.querySelector("#staff-visible-count").textContent =
            `${activeWorks.length} ${activeWorks.length === 1 ? "trabalho visível" : "trabalhos visíveis"}`;
        renderWorkList(activeList, activeWorks, selectedWorkId, selectActiveWork, "Não existem trabalhos operacionais.");
        renderWorkList(
            completedList,
            completedWorks,
            null,
            null,
            "Ainda não existem trabalhos concluídos.",
            (work) => `/trabalhos/${encodeURIComponent(work.id)}/`,
        );
        renderWorkList(notesWorkList, activeWorks, selectedNotesWorkId, selectNotesWork, "Não existem trabalhos operacionais.");

        if (selectedWorkId && activeWorks.some((work) => work.id === selectedWorkId)) {
            await selectActiveWork(activeWorks.find((work) => work.id === selectedWorkId), false);
        } else if (activeWorks.length) {
            await selectActiveWork(activeWorks[0], false);
        } else {
            activeDetail.replaceChildren(makeElement("p", "portal-empty-state", "Não existem trabalhos operacionais."));
        }
        if (!initialRoute && ["available", "completed", "notes"].includes(requestedView)) {
            showView(requestedView);
        }
        if (selectedNotesWorkId && activeWorks.some((work) => work.id === selectedNotesWorkId)) {
            await selectNotesWork(activeWorks.find((work) => work.id === selectedNotesWorkId));
        }
        setNotice("");
    } catch (error) {
        setNotice(error.message || "Não foi possível carregar a área do colaborador.", true);
    } finally {
        refresh.disabled = false;
    }
}

loadPortal();
