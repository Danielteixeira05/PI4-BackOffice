import { apiRequest, clearSession } from "./api.js";
import { createCell, formatDate, statusTone } from "./admin-ui.js";
import { configureStaffArea, hasCapability } from "./staff-area.js?v=20261218-0001";

const completedStates = new Set(["Concluído", "Entregue"]);
const historyRows = document.querySelector("#history-rows");
const searchInput = document.querySelector("#history-search");
const stateFilter = document.querySelector("#history-state");
const statusMessage = document.querySelector("#history-status");
const refreshButton = document.querySelector("#refresh-history");
let historyWorks = [];
let currentUser = null;
let workToReopen = null;

document.querySelector("#logout-button").addEventListener("click", () => {
    clearSession();
    window.location.replace("/");
});

function populateStateFilter() {
    stateFilter.replaceChildren();

    const allStates = document.createElement("option");
    allStates.value = "";
    allStates.textContent = "Todos os estados";
    stateFilter.append(allStates);

    const states = [...new Set(historyWorks.map((work) => work.estado).filter(Boolean))]
        .sort((a, b) => a.localeCompare(b, "pt-PT"));
    for (const state of states) {
        const option = document.createElement("option");
        option.value = state;
        option.textContent = state;
        stateFilter.append(option);
    }
}

function renderHistory() {
    const searchTerm = searchInput.value.trim().toLocaleLowerCase("pt-PT");
    const selectedState = stateFilter.value;
    const filteredWorks = historyWorks.filter((work) => {
        const searchableText = [
            work.id,
            work.paciente_nome,
            work.tipo_trabalho_nome,
            work.natureza,
        ].filter(Boolean).join(" ").toLocaleLowerCase("pt-PT");

        return (!searchTerm || searchableText.includes(searchTerm))
            && (!selectedState || work.estado === selectedState);
    }).sort((a, b) => {
        const dateOrder = (b.data_finalizacao || "").localeCompare(a.data_finalizacao || "");
        return dateOrder || b.id - a.id;
    });

    document.querySelector("#history-count").textContent =
        `${filteredWorks.length} de ${historyWorks.length} ${historyWorks.length === 1 ? "trabalho" : "trabalhos"}`;
    statusMessage.textContent = searchTerm || selectedState
        ? `${filteredWorks.length} resultados encontrados.`
        : `${historyWorks.length} ${historyWorks.length === 1 ? "trabalho no histórico." : "trabalhos no histórico."}`;
    historyRows.replaceChildren();

    if (filteredWorks.length === 0) {
        const row = document.createElement("tr");
        const message = historyWorks.length === 0
            ? "Ainda não existem trabalhos concluídos ou entregues."
            : "Nenhum trabalho corresponde aos filtros selecionados.";
        const cell = createCell(message, "table-placeholder");
        cell.colSpan = 6;
        row.append(cell);
        historyRows.append(row);
        return;
    }

    for (const work of filteredWorks) {
        const row = document.createElement("tr");
        row.append(
            createCell(`#${work.id}`, "work-id"),
            createCell(work.paciente_nome),
            createCell(work.tipo_trabalho_nome || work.natureza),
        );

        const stateCell = document.createElement("td");
        const badge = document.createElement("span");
        badge.className = `status-pill ${statusTone(work.estado)}`;
        badge.textContent = work.estado || "Sem estado";
        stateCell.append(badge);
        row.append(
            stateCell,
            createCell(formatDate(work.data_finalizacao, "Sem registo")),
        );

        const actionsCell = document.createElement("td");
        const openLink = document.createElement("a");
        openLink.className = "btn btn-outline-gold btn-sm";
        openLink.href = `/trabalhos/${encodeURIComponent(work.id)}/`;
        openLink.textContent = "Abrir trabalho";
        actionsCell.append(openLink);

        if (hasCapability(currentUser, "gerir_trabalhos")) {
            const reopenButton = document.createElement("button");
            reopenButton.className = "btn btn-gold btn-sm";
            reopenButton.type = "button";
            reopenButton.textContent = "Reabrir trabalho";
            reopenButton.addEventListener("click", () => openReopenDialog(work));
            actionsCell.append(reopenButton);
        }
        row.append(actionsCell);
        historyRows.append(row);
    }
}

function openReopenDialog(work) {
    workToReopen = work;
    document.querySelector("#history-reopen-reason").value = "";
    document.querySelector("#history-reopen-error").hidden = true;
    document.querySelector("#history-reopen-dialog").showModal();
}

async function reopenWork(event) {
    event.preventDefault();
    if (!workToReopen) {
        return;
    }

    const reason = document.querySelector("#history-reopen-reason").value.trim();
    const submit = document.querySelector("#history-reopen-submit");
    const error = document.querySelector("#history-reopen-error");
    if (!reason) {
        error.textContent = "Indica a reparação ou o motivo da reabertura.";
        error.hidden = false;
        return;
    }

    submit.disabled = true;
    statusMessage.classList.remove("dashboard-status-error");
    statusMessage.textContent = `A reabrir o trabalho #${workToReopen.id}…`;
    try {
        const result = await apiRequest(
            `/api/v1/trabalhos/${workToReopen.id}/reabrir/`,
            { method: "POST", body: { justificacao: reason } },
        );
        document.querySelector("#history-reopen-dialog").close();
        const loaded = await loadHistory();
        if (loaded) {
            statusMessage.textContent = result.detail || "Trabalho reaberto.";
        }
    } catch (error) {
        const message = error.message || "Não foi possível reabrir o trabalho.";
        document.querySelector("#history-reopen-error").textContent = message;
        document.querySelector("#history-reopen-error").hidden = false;
        statusMessage.textContent = message;
        statusMessage.classList.add("dashboard-status-error");
    } finally {
        submit.disabled = false;
    }
}

async function loadHistory() {
    refreshButton.disabled = true;
    statusMessage.classList.remove("dashboard-status-error");
    statusMessage.textContent = "A carregar histórico…";

    try {
        currentUser = await apiRequest("/api/v1/auth/me/");
        if (!hasCapability(currentUser, "historico_equipa")) {
            clearSession();
            window.location.replace("/");
            return;
        }

        configureStaffArea(currentUser);
        const result = await apiRequest("/api/v1/trabalhos/realizados/");
        document.querySelector("#sidebar-email").textContent = currentUser.email;
        historyWorks = result.filter((work) => completedStates.has(work.estado));
        populateStateFilter();
        renderHistory();
        return true;
    } catch (error) {
        statusMessage.textContent = error.message || "Não foi possível carregar o histórico.";
        statusMessage.classList.add("dashboard-status-error");
        historyRows.replaceChildren();
        return false;
    } finally {
        refreshButton.disabled = false;
    }
}

searchInput.addEventListener("input", renderHistory);
stateFilter.addEventListener("change", renderHistory);
refreshButton.addEventListener("click", loadHistory);
document.querySelector("#history-reopen-form").addEventListener("submit", reopenWork);
document.querySelector("#history-reopen-cancel").addEventListener("click", () => {
    document.querySelector("#history-reopen-dialog").close();
});

loadHistory();
