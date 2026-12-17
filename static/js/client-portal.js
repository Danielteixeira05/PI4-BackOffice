import { apiRequest, clearSession } from "./api.js";
import { formatDate, statusTone } from "./admin-ui.js";

const notice = document.querySelector("#client-notice");
const navButtons = [...document.querySelectorAll("[data-client-view-button]")];
const clientViews = [...document.querySelectorAll("[data-client-view]")];
const orderFilesInput = document.querySelector("#client-order-files");
const orderFilesList = document.querySelector("#client-order-selected-files");
let currentUser;
let profile;
let works = [];
let messages = [];
let ordersFilter = "";
const selectedMaterials = new Set();
const selectedTeeth = new Set();
const selectedOrderFiles = [];
const maximumOrderFiles = 5;
const maximumOrderFileSize = 25 * 1024 * 1024;
const maximumOrderFilesSize = 50 * 1024 * 1024;

function getLocalDateValue(date) {
    const year = date.getFullYear();
    const month = String(date.getMonth() + 1).padStart(2, "0");
    const day = String(date.getDate()).padStart(2, "0");
    return `${year}-${month}-${day}`;
}

function setMinimumOrderDates() {
    const today = getLocalDateValue(new Date());
    document.querySelectorAll(
        '#client-order-form input[type="date"]',
    ).forEach((input) => {
        input.min = today;
    });
    return today;
}

setMinimumOrderDates();

document.querySelector("#client-logout").addEventListener("click", () => {
    clearSession();
    window.location.replace("/");
});

navButtons.forEach((button) => {
    button.addEventListener("click", () => showView(button.dataset.clientViewButton));
});

document.querySelectorAll("[data-client-dashboard-filter]").forEach((card) => {
    const activate = () => {
        const filter = card.dataset.clientDashboardFilter;
        if (filter === "messages") {
            showView("messages");
        } else {
            showView("orders", filter);
        }
    };
    card.addEventListener("click", activate);
    card.addEventListener("keydown", (event) => {
        if (event.key === "Enter" || event.key === " ") {
            event.preventDefault();
            activate();
        }
    });
});

document.querySelector("#client-orders-clear-filter").addEventListener("click", () => {
    showView("orders", "");
});

document.querySelector("#client-order-form").addEventListener("submit", submitOrder);
orderFilesInput.addEventListener("change", addOrderFiles);
document.querySelector("#client-order-cancel").addEventListener("click", () => showView("overview"));
document.querySelector("#client-order-type-tabs").addEventListener("click", (event) => {
    const button = event.target.closest("[data-type-id]");
    if (button) {
        selectWorkType(button.dataset.typeId);
    }
});
document.querySelector("#client-order-nature-toggle").addEventListener("click", (event) => {
    const button = event.target.closest("[data-nature]");
    if (!button) {
        return;
    }
    document.querySelector("#client-order-nature").value = button.dataset.nature;
    document.querySelectorAll("#client-order-nature-toggle [data-nature]").forEach((option) => {
        const selected = option === button;
        option.classList.toggle("selected", selected);
        option.setAttribute("aria-pressed", String(selected));
    });
});
document.querySelector("#client-order-add-material").addEventListener("click", addSelectedMaterial);
document.querySelector("#client-order-material-name").addEventListener("keydown", (event) => {
    if (event.key === "Enter") {
        event.preventDefault();
        addSelectedMaterial();
    }
});
document.querySelector("#client-message-form").addEventListener("submit", submitMessage);
document.querySelector("#client-billing-form").addEventListener("submit", saveBillingProfile);
document.querySelector("#client-all-orders").addEventListener("click", handleOrderClick);
document.querySelector("#client-overview-orders").addEventListener("click", handleOrderClick);
document.querySelector("#client-all-orders").addEventListener("keydown", handleOrderKeydown);
document.querySelector("#client-overview-orders").addEventListener("keydown", handleOrderKeydown);

const requestedView = new URLSearchParams(window.location.search).get("view");
if (navButtons.some((button) => button.dataset.clientViewButton === requestedView)) {
    showView(requestedView, new URLSearchParams(window.location.search).get("filtro") || "");
}

function showView(name, filter = "") {
    if (name === "orders") {
        ordersFilter = filter;
    }
    navButtons.forEach((button) => {
        const selected = button.dataset.clientViewButton === name;
        button.classList.toggle("active", selected);
        button.setAttribute("aria-current", selected ? "page" : "false");
    });
    clientViews.forEach((view) => {
        view.hidden = view.dataset.clientView !== name;
    });
    const titles = {
        overview: "Visão Geral",
        "new-order": "Novo Pedido",
        orders: "Os meus Pedidos",
        messages: "Mensagens",
        billing: "Dados de Faturação",
    };
    document.querySelector("#client-page-title").textContent = titles[name];
    document.querySelector("#client-breadcrumb").textContent = titles[name].toLocaleUpperCase("pt-PT");
    const params = new URLSearchParams(window.location.search);
    if (name === "overview") {
        params.delete("view");
    } else {
        params.set("view", name);
    }
    if (name === "orders" && ordersFilter) {
        params.set("filtro", ordersFilter);
    } else {
        params.delete("filtro");
    }
    const query = params.toString();
    window.history.replaceState(
        null,
        "",
        `${window.location.pathname}${query ? `?${query}` : ""}${window.location.hash}`,
    );
    if (name === "orders") {
        renderOrders();
    }
    setNotice("");
    if (name === "messages") {
        markIncomingMessagesRead();
    }
}

function setNotice(message, isError = false) {
    notice.textContent = message;
    notice.classList.toggle("portal-notice-error", isError);
}

function renderOrderFiles() {
    orderFilesList.replaceChildren();
    selectedOrderFiles.forEach(({ file }, index) => {
        const chip = makeElement("span", "selected-item");
        const name = makeElement(
            "span",
            "",
            `${file.name} · ${(file.size / (1024 * 1024)).toFixed(2)} MB`,
        );
        const remove = makeElement("button", "", "×");
        remove.type = "button";
        remove.setAttribute("aria-label", `Remover ${file.name}`);
        remove.addEventListener("click", () => {
            selectedOrderFiles.splice(index, 1);
            renderOrderFiles();
        });
        chip.append(name, remove);
        orderFilesList.append(chip);
    });
}

function addOrderFiles(event) {
    const input = event.currentTarget;
    const files = [...input.files];
    let validationMessage = "";
    let acceptedCount = 0;
    input.value = "";

    for (const file of files) {
        if (selectedOrderFiles.length >= maximumOrderFiles) {
            validationMessage = `Podes anexar no máximo ${maximumOrderFiles} ficheiros.`;
            break;
        }
        if (!file.size) {
            validationMessage ||= `O ficheiro "${file.name}" está vazio.`;
            continue;
        }
        if (file.size > maximumOrderFileSize) {
            validationMessage ||= `"${file.name}" excede o limite de 25 MB.`;
            continue;
        }
        const totalSize = selectedOrderFiles.reduce(
            (total, selected) => total + selected.file.size,
            0,
        );
        if (totalSize + file.size > maximumOrderFilesSize) {
            validationMessage = "O tamanho total dos ficheiros não pode exceder 50 MB.";
            break;
        }
        selectedOrderFiles.push({ file });
        acceptedCount += 1;
    }

    renderOrderFiles();
    if (validationMessage) {
        setNotice(validationMessage, true);
    } else if (acceptedCount > 0) {
        setNotice(`${selectedOrderFiles.length} ${selectedOrderFiles.length === 1 ? "ficheiro selecionado" : "ficheiros selecionados"}.`);
    }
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

function getArray(data) {
    if (Array.isArray(data)) {
        return data;
    }
    return Array.isArray(data?.results) ? data.results : [];
}

function initials(name, fallback) {
    const words = (name || fallback || "").trim().split(/\s+/).filter(Boolean);
    return words.slice(0, 2).map((word) => word[0]).join("").toLocaleUpperCase("pt-PT") || "CL";
}

function updateProfileUI() {
    const clinicName = profile.nome || "A tua clínica";
    const email = currentUser.email || "";
    document.querySelector("#client-user-name").textContent = clinicName;
    document.querySelector("#client-user-email").textContent = email;
    document.querySelector("#client-greeting-name").textContent = clinicName;
    document.querySelector("#client-clinic-name").textContent = clinicName;
    document.querySelector("#client-clinic-tag").textContent = clinicName.toLocaleUpperCase("pt-PT");
    document.querySelector("#client-order-clinic").value = clinicName;
    const avatar = initials(clinicName, email);
    document.querySelector("#client-avatar").textContent = avatar;
    const form = document.querySelector("#client-billing-form");
    for (const field of ["nome", "nif", "email_contacto", "telefone", "morada"]) {
        form.elements.namedItem(field).value = profile[field] || "";
    }
}

function updateStats() {
    const activeWorks = works.filter((work) => !isFinalClientWork(work));
    const processingWorks = works.filter((work) =>
        (work.estado || "").toLocaleLowerCase("pt-PT") === "em processamento",
    );
    const unread = messages.filter((message) =>
        message.destinatario_id === currentUser.id && !message.lida_em,
    );
    document.querySelector("#client-active-total").textContent = String(activeWorks.length);
    document.querySelector("#client-processing-total").textContent = String(processingWorks.length);
    document.querySelector("#client-message-total").textContent = String(unread.length).padStart(2, "0");

    const pending = works.filter((work) => work.estado === "Em Avaliação").length;
    const pendingBadge = document.querySelector("#client-pending-count");
    pendingBadge.hidden = pending === 0;
    pendingBadge.textContent = String(pending);
    const unreadBadge = document.querySelector("#client-unread-count");
    unreadBadge.hidden = unread.length === 0;
    unreadBadge.textContent = String(unread.length);
}

function createWorkRow(work) {
    const row = makeElement("tr");
    row.dataset.workId = String(work.id);
    row.tabIndex = 0;
    row.setAttribute(
        "aria-label",
        `Abrir ficha do trabalho ${work.id}, ${work.paciente_nome || "paciente por identificar"}`,
    );
    const patientCell = makeElement("td");
    const patient = makeElement("strong", "client-order-patient", work.paciente_nome || "Paciente por identificar");
    const description = makeElement(
        "small",
        "",
        `#TR ${work.id} · ${work.tipo_trabalho_nome || work.natureza || "Trabalho"}`,
    );
    const patientLink = makeElement("a", "client-order-row-link");
    patientLink.href = `/cliente/trabalhos/${work.id}/`;
    patientLink.append(patient, description);
    patientCell.append(patientLink);
    const stateCell = makeElement("td");
    stateCell.append(makeElement("span", `status-pill ${statusTone(work.estado)}`, work.estado || "Sem estado"));
    const consultationCell = makeElement(
        "td",
        "",
        formatDate(work.data_proxima_consulta, "Sem data registada"),
    );
    const actionCell = makeElement("td");
    const openButton = makeElement("button", "client-order-open", "›");
    openButton.type = "button";
    openButton.dataset.workId = String(work.id);
    openButton.setAttribute("aria-label", `Ver trabalho ${work.id}`);
    actionCell.append(openButton);
    row.append(patientCell, stateCell, consultationCell, actionCell);
    return row;
}

function renderOrders() {
    for (const selector of ["#client-overview-orders", "#client-all-orders"]) {
        const body = document.querySelector(selector);
        body.replaceChildren();
        const list = selector === "#client-all-orders"
            ? works.filter((work) => matchesOrdersFilter(work, ordersFilter))
            : works;
        if (selector === "#client-all-orders") {
            const labels = {
                active: "Pedidos ativos",
                processing: "Pedidos em processamento",
            };
            const label = labels[ordersFilter] || "Todos os pedidos";
            document.querySelector("#client-orders-filter-label").textContent =
                `${label} · ${list.length}`;
            document.querySelector("#client-orders-clear-filter").hidden = !ordersFilter;
        }
        if (list.length === 0) {
            const row = makeElement("tr");
            const message = works.length === 0
                ? "Ainda não existem pedidos associados à tua clínica."
                : "Não existem trabalhos para este filtro.";
            row.append(makeElement("td", "portal-table-placeholder", message));
            row.firstElementChild.colSpan = 4;
            body.append(row);
            continue;
        }
        list.forEach((work) => body.append(createWorkRow(work)));
    }
}

function matchesOrdersFilter(work, filter) {
    if (filter === "active") {
        return !isFinalClientWork(work);
    }
    if (filter === "processing") {
        return (work.estado || "").toLocaleLowerCase("pt-PT") === "em processamento";
    }
    return true;
}

function isFinalClientWork(work) {
    const state = (work.estado || "").toLocaleLowerCase("pt-PT");
    return state.includes("conclu")
        || state.includes("entreg")
        || state.includes("cancel");
}

function handleOrderClick(event) {
    if (event.target.closest("a[href]")) {
        return;
    }
    const row = event.target.closest("tr[data-work-id]");
    if (!row) {
        return;
    }
    openWorkDetail(row.dataset.workId);
}

function handleOrderKeydown(event) {
    if (
        event.target.matches("tr[data-work-id]")
        && (event.key === "Enter" || event.key === " ")
    ) {
        event.preventDefault();
        openWorkDetail(event.target.dataset.workId);
    }
}

function openWorkDetail(workId) {
    const work = works.find((item) => item.id === Number(workId));
    if (work) {
        window.location.assign(`/cliente/trabalhos/${work.id}/`);
    }
}

function selectWorkType(typeId) {
    document.querySelector("#client-order-type-id").value = typeId;
    document.querySelectorAll("#client-order-type-tabs [data-type-id]").forEach((button) => {
        const selected = button.dataset.typeId === typeId;
        button.classList.toggle("selected", selected);
        button.setAttribute("aria-pressed", String(selected));
    });
}

function renderMaterials() {
    const container = document.querySelector("#client-order-selected-materials");
    container.replaceChildren();
    for (const name of selectedMaterials) {
        const chip = makeElement("span", "selected-item");
        const label = makeElement("span", "", name);
        const remove = makeElement("button", "", "×");
        remove.type = "button";
        remove.setAttribute("aria-label", `Remover ${name}`);
        remove.addEventListener("click", () => {
            selectedMaterials.delete(name);
            renderMaterials();
        });
        chip.append(label, remove);
        container.append(chip);
    }
}

function addSelectedMaterial() {
    const input = document.querySelector("#client-order-material-name");
    const name = input.value.trim();
    if (!name) {
        input.focus();
        return;
    }
    if ([...selectedMaterials].some((material) =>
        material.toLocaleLowerCase("pt-PT") === name.toLocaleLowerCase("pt-PT"))) {
        setNotice("Esse material já foi adicionado.", true);
        input.focus();
        return;
    }
    if (selectedMaterials.size >= 20) {
        setNotice("Podes adicionar no máximo 20 materiais.", true);
        return;
    }

    selectedMaterials.add(name);
    input.value = "";
    renderMaterials();
    setNotice("Material adicionado.");
}

function buildClientOdontogram() {
    const odontogram = document.querySelector("#client-order-odontogram");
    const upper = [18,17,16,15,14,13,12,11,21,22,23,24,25,26,27,28];
    const lower = [48,47,46,45,44,43,42,41,31,32,33,34,35,36,37,38];

    for (const [arch, rowNumbers] of [["upper", upper], ["lower", lower]]) {
        const row = makeElement("div", "odontogram-row");
        row.dataset.arch = arch;
        rowNumbers.forEach((number, index) => {
            const button = makeElement("button", "tooth");
            button.type = "button";
            button.dataset.tooth = String(number);
            const curveOffset = Math.round((7.5 - Math.abs(index - 7.5)) * 1.5);
            button.style.setProperty(
                "--arch-offset",
                `${arch === "upper" ? curveOffset : -curveOffset}px`,
            );
            button.setAttribute("aria-label", `Dente ${number}`);
            button.setAttribute("aria-pressed", "false");
            button.title = `Dente ${number}`;
            button.innerHTML = `<span class="tooth-number">${number}</span><span class="tooth-shape" aria-hidden="true"></span>`;
            button.addEventListener("click", () => {
                if (selectedTeeth.has(number)) {
                    selectedTeeth.delete(number);
                    button.classList.remove("selected");
                    button.setAttribute("aria-pressed", "false");
                } else {
                    selectedTeeth.add(number);
                    button.classList.add("selected");
                    button.setAttribute("aria-pressed", "true");
                }
            });
            row.append(button);
        });
        odontogram.append(row);
    }

    document.querySelector("#client-order-clear-teeth").addEventListener("click", () => {
        selectedTeeth.clear();
        odontogram.querySelectorAll(".tooth.selected").forEach((button) => {
            button.classList.remove("selected");
            button.setAttribute("aria-pressed", "false");
        });
    });
}

buildClientOdontogram();

function renderCatalog(catalog) {
    const typeTabs = document.querySelector("#client-order-type-tabs");
    typeTabs.replaceChildren();
    (catalog.tipos_trabalho || []).forEach((item) => {
        const button = makeElement("button", "", item.nome);
        button.type = "button";
        button.dataset.typeId = String(item.id);
        button.setAttribute("aria-pressed", "false");
        typeTabs.append(button);
    });
}

function renderMessageThread() {
    const thread = document.querySelector("#client-message-thread");
    thread.replaceChildren();
    if (messages.length === 0) {
        thread.append(makeElement("p", "portal-empty-state", "Ainda não existem mensagens. Envia uma mensagem para iniciar a conversa."));
        return;
    }
    messages.forEach((message) => {
        const isOwn = message.remetente_id === currentUser.id;
        const item = makeElement("article", `client-message-bubble${isOwn ? " own" : ""}`);
        const sender = isOwn ? "Tu" : "Laboratório";
        const date = new Intl.DateTimeFormat("pt-PT", {
            dateStyle: "medium",
            timeStyle: "short",
        }).format(new Date(message.enviada_em));
        item.append(
            makeElement("small", "client-message-meta", `${sender} · ${date}`),
            makeElement("p", "", message.conteudo),
        );
        if (message.trabalho_id) {
            item.append(makeElement("small", "client-message-work", `Trabalho #${message.trabalho_id}`));
        }
        thread.append(item);
    });
    thread.scrollTop = thread.scrollHeight;
}

function renderMessageWorkChoices() {
    const select = document.querySelector("#client-message-work");
    select.replaceChildren(makeElement("option", "", "Mensagem geral"));
    select.firstElementChild.value = "";
    works.forEach((work) => {
        const option = makeElement("option", "", `#${work.id} · ${work.paciente_nome}`);
        option.value = String(work.id);
        select.append(option);
    });
}

async function markIncomingMessagesRead() {
    const unread = messages.filter((message) =>
        message.destinatario_id === currentUser.id && !message.lida_em,
    );
    if (unread.length === 0) {
        return;
    }
    try {
        await Promise.all(unread.map((message) =>
            apiRequest(`/api/v1/cliente/mensagens/${message.id}/ler/`, { method: "POST" }),
        ));
        messages = getArray(await apiRequest("/api/v1/cliente/mensagens/"));
        renderMessageThread();
        updateStats();
    } catch (error) {
        setNotice(error.message || "Não foi possível atualizar o estado das mensagens.", true);
    }
}

async function submitOrder(event) {
    event.preventDefault();
    const form = event.currentTarget;
    const submit = document.querySelector("#client-order-submit");
    const today = setMinimumOrderDates();
    const pastDateInput = [...form.querySelectorAll('input[type="date"]')]
        .find((input) => input.value && input.value < today);
    if (pastDateInput) {
        setNotice("Não é possível selecionar uma data no passado.", true);
        pastDateInput.focus();
        return;
    }
    const formData = new FormData(form);
    const typeId = document.querySelector("#client-order-type-id").value;
    if (!typeId) {
        setNotice("Seleciona o tipo de trabalho.", true);
        document.querySelector("#client-order-type-tabs [data-type-id]")?.focus();
        return;
    }
    const age = formData.get("paciente_idade");
    const payload = {
        paciente_nome: formData.get("paciente_nome"),
        paciente_idade: age ? Number(age) : null,
        paciente_sexo: formData.get("paciente_sexo"),
        tipo_trabalho_id: Number(typeId),
        natureza: document.querySelector("#client-order-nature").value,
        materiais: [...selectedMaterials],
        dentes: [...selectedTeeth].sort((a, b) => a - b),
        cor: formData.get("cor"),
        observacoes: formData.get("observacoes"),
        data_proxima_consulta: formData.get("data_proxima_consulta") || null,
        data_limite: formData.get("data_limite") || null,
        prioridade: formData.get("prioridade"),
    };
    let body = payload;
    if (selectedOrderFiles.length) {
        body = new FormData();
        for (const [key, value] of Object.entries(payload)) {
            if (value === null || value === undefined) continue;
            if (Array.isArray(value)) {
                value.forEach((item, index) => {
                    body.append(`${key}[${index}]`, String(item));
                });
            } else {
                body.append(key, String(value));
            }
        }
        selectedOrderFiles.forEach(({ file }) => {
            body.append("ficheiros", file, file.name);
        });
    }
    submit.disabled = true;
    setNotice("A enviar o pedido…");
    try {
        await apiRequest("/api/v1/cliente/pedidos/", { method: "POST", body });
        form.reset();
        selectedOrderFiles.splice(0, selectedOrderFiles.length);
        renderOrderFiles();
        selectedMaterials.clear();
        renderMaterials();
        selectedTeeth.clear();
        document.querySelectorAll("#client-order-odontogram .tooth.selected").forEach((button) => {
            button.classList.remove("selected");
            button.setAttribute("aria-pressed", "false");
        });
        document.querySelector("#client-order-type-id").value = "";
        document.querySelectorAll("#client-order-type-tabs [data-type-id]").forEach((button) => {
            button.classList.remove("selected");
            button.setAttribute("aria-pressed", "false");
        });
        document.querySelectorAll("#client-order-nature-toggle [data-nature]").forEach((button) => {
            const selected = button.dataset.nature === "Digital";
            button.classList.toggle("selected", selected);
            button.setAttribute("aria-pressed", String(selected));
        });
        await loadPortalData();
        showView("orders");
        setNotice("Pedido enviado e registado como “Em Avaliação”.");
    } catch (error) {
        setNotice(error.message || "Não foi possível enviar o pedido.", true);
    } finally {
        submit.disabled = false;
    }
}

async function submitMessage(event) {
    event.preventDefault();
    const form = event.currentTarget;
    const submit = document.querySelector("#client-message-submit");
    const formData = new FormData(form);
    const body = { conteudo: formData.get("conteudo") };
    if (formData.get("trabalho_id")) {
        body.trabalho_id = Number(formData.get("trabalho_id"));
    }
    submit.disabled = true;
    setNotice("A enviar mensagem…");
    try {
        await apiRequest("/api/v1/cliente/mensagens/", { method: "POST", body });
        form.elements.namedItem("conteudo").value = "";
        messages = getArray(await apiRequest("/api/v1/cliente/mensagens/"));
        renderMessageThread();
        updateStats();
        setNotice("Mensagem enviada.");
    } catch (error) {
        setNotice(error.message || "Não foi possível enviar a mensagem.", true);
    } finally {
        submit.disabled = false;
    }
}

async function saveBillingProfile(event) {
    event.preventDefault();
    const form = event.currentTarget;
    const submit = document.querySelector("#client-billing-submit");
    const formData = new FormData(form);
    const body = Object.fromEntries(
        ["nome", "nif", "email_contacto", "telefone", "morada"]
            .map((field) => [field, formData.get(field)]),
    );
    submit.disabled = true;
    setNotice("A guardar dados de faturação…");
    try {
        profile = await apiRequest("/api/v1/cliente/perfil/", { method: "PATCH", body });
        updateProfileUI();
        setNotice("Dados de faturação guardados.");
    } catch (error) {
        setNotice(error.message || "Não foi possível guardar os dados.", true);
    } finally {
        submit.disabled = false;
    }
}

async function loadPortalData() {
    const [profileResult, worksResult, messagesResult, catalog] = await Promise.all([
        apiRequest("/api/v1/cliente/perfil/"),
        apiRequest("/api/v1/trabalhos/"),
        apiRequest("/api/v1/cliente/mensagens/"),
        apiRequest("/api/v1/cliente/catalogo/"),
    ]);
    profile = profileResult;
    works = getArray(worksResult);
    messages = getArray(messagesResult);
    updateProfileUI();
    renderCatalog(catalog);
    renderOrders();
    renderMessageThread();
    renderMessageWorkChoices();
    updateStats();
}

async function loadPortal() {
    setNotice("A carregar os teus dados…");
    try {
        currentUser = await apiRequest("/api/v1/auth/me/");
        if (currentUser.perfil !== "cliente") {
            const destinations = {
                administrador: "/dashboard/",
                colaborador: "/colaborador/",
            };
            window.location.replace(destinations[currentUser.perfil] || "/");
            return;
        }
        await loadPortalData();
        setNotice("");
    } catch (error) {
        setNotice(error.message || "Não foi possível carregar o portal do cliente.", true);
    }
}

loadPortal();
