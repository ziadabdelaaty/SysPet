
// ==========================================
// 1. CONFIGURATION
// ==========================================

// true  = made-up numbers, to work on the page alone.
// false = real numbers from data/status.json, written by status.sh.

const DEMO_MODE = false;

const API_URL = "data/status.json";

// If the newest reading is older than this, the collector has stopped.
const MAX_AGE_SECONDS = 30;

const UPDATE_INTERVAL = 5000;


// ==========================================
// 2. PET MOODS
// ==========================================

const moods = {

    happy: {
        face: "(^_^)",
        icon: "😊",
        name: "Happy",
        message: "Everything looks good!",
        description: "Your PC is in great shape!",
        color: "#35d88a"
    },

    tired: {
        face: "(-_-)z",
        icon: "😴",
        name: "Tired",
        message: "I'm working too hard!",
        description: "Your CPU usage is getting high.",
        color: "#ffb84d"
    },

    hungry: {
        face: "(o_o)~",
        icon: "🍽️",
        name: "Hungry",
        message: "I need some space!",
        description: "Your disk is running out of free space.",
        color: "#ff994d"
    },

    feverish: {
        face: "(>_<)",
        icon: "🥵",
        name: "Feverish",
        message: "It's getting too hot!",
        description: "Your system temperature is high.",
        color: "#ff6677"
    },

    scared: {
        face: "(O_O)!",
        icon: "😨",
        name: "Scared",
        message: "Something suspicious happened!",
        description: "The Guard Dog detected a security event.",
        color: "#b28aff"
    },

    worried: {
        face: "(._.)?",
        icon: "😟",
        name: "Worried",
        message: "I'm worried about what's coming!",
        description: "The Brain predicts a possible problem.",
        color: "#64b5ff"
    },

    sleeping: {
        face: "(u_u)",
        icon: "💤",
        name: "Sleeping",
        message: "Shhh... I'm sleeping.",
        description: "Your computer has been inactive.",
        color: "#9da8bb"
    }

};


// ==========================================
// 3. INITIAL DATA
// ==========================================

// These are demonstration values.
// They are NOT real computer measurements.

let systemData = {
    cpu: 18,
    ram: 42,
    disk: 57,
    temperature: 48,

    mood: "happy",

    prediction: {
        status: "No issues predicted!",
        reason: "Your system seems stable for the next 30 minutes."
    },

    alerts: [
        {
            time: "17:20",
            message: "Everything is normal.",
            type: "normal"
        },
        {
            time: "16:50",
            message: "System running smoothly.",
            type: "normal"
        },
        {
            time: "16:30",
            message: "High CPU usage detected.",
            type: "warning"
        },
        {
            time: "15:45",
            message: "All clear.",
            type: "normal"
        },
        {
            time: "14:20",
            message: "System running smoothly.",
            type: "normal"
        }
    ]
};


// Store the measurements for the chart.

let history = [];

let previewMood = "auto";


// ==========================================
// 4. SELECT HTML ELEMENTS
// ==========================================

const elements = {

    cpu: document.getElementById("cpu-value"),
    ram: document.getElementById("ram-value"),
    disk: document.getElementById("disk-value"),
    temperature: document.getElementById("temp-value"),

    cpuBar: document.getElementById("cpu-bar"),
    ramBar: document.getElementById("ram-bar"),
    diskBar: document.getElementById("disk-bar"),
    tempBar: document.getElementById("temp-bar"),

    petFace: document.getElementById("pet-face"),
    moodName: document.getElementById("mood-name"),
    moodIcon: document.getElementById("mood-icon"),

    petMessage: document.getElementById("pet-message"),
    moodDescription: document.getElementById("mood-description"),

    moodBadge: document.getElementById("mood-badge"),

    predictionStatus: document.getElementById("prediction-status"),
    predictionReason: document.getElementById("prediction-reason"),

    alertsList: document.getElementById("alerts-list"),
    alertCount: document.getElementById("alert-count"),

    clock: document.getElementById("clock"),
    connectionStatus: document.getElementById("connection-status"),

    moodPreview: document.getElementById("mood-preview"),

    chart: document.getElementById("system-chart")

};


// ==========================================
// 5. UPDATE THE CLOCK
// ==========================================

function updateClock() {

    const now = new Date();

    elements.clock.textContent =
        now.toLocaleTimeString();

}

updateClock();

setInterval(updateClock, 1000);


// ==========================================
// 6. UPDATE METRIC CARDS
// ==========================================

function updateMetrics(data) {

    const cpu = Number(data.cpu);
    const ram = Number(data.ram);
    const disk = Number(data.disk);

    // WSL and VMs have no temperature sensor: the value is null there.
    const hasTemperature = data.temperature !== null;
    const temperature = hasTemperature ? Number(data.temperature) : 0;

    if (
        ![cpu, ram, disk, temperature].every(Number.isFinite) ||
        cpu < 0 || cpu > 100 ||
        ram < 0 || ram > 100 ||
        disk < 0 || disk > 100 ||
        temperature < 0
    ) {
        throw new Error("Invalid system metric values.");
    }

    elements.cpu.textContent = cpu.toFixed(1) + "%";
elements.ram.textContent = ram.toFixed(1) + "%";
elements.disk.textContent = disk.toFixed(1) + "%";
elements.temperature.textContent =
    hasTemperature ? temperature.toFixed(1) + "°C" : "N/A";

    elements.cpuBar.style.width = cpu + "%";
    elements.ramBar.style.width = ram + "%";
    elements.diskBar.style.width = disk + "%";

    // Temperature bar uses 100°C as its display scale.
    elements.tempBar.style.width =
        Math.min(temperature, 100) + "%";

}


// ==========================================
// 7. UPDATE PET MOOD
// ==========================================

function updateMood(moodKey) {

    const mood = moods[moodKey];

    if (!mood) {
        console.error("Unknown pet mood:", moodKey);
        return;
    }

    elements.petFace.textContent = mood.face;

    elements.moodName.textContent = mood.name;

    elements.moodIcon.textContent = mood.icon;

    elements.petMessage.textContent = mood.message;

    elements.moodDescription.textContent =
        mood.description;

    elements.moodBadge.style.color = mood.color;

    const kajoImage = document.getElementById("kajo-image");

kajoImage.className = "kajo-image mood-" + moodKey;

}


// ==========================================
// 8. UPDATE BRAIN PREDICTION
// ==========================================

function updatePrediction(prediction) {

    if (!prediction) {
        return;
    }

    elements.predictionStatus.textContent =
        prediction.status || "No prediction available";

    elements.predictionReason.textContent =
        prediction.reason || "No additional information.";

}


// ==========================================
// 9. UPDATE RECENT ALERTS
// ==========================================

function updateAlerts(alerts) {

    elements.alertsList.innerHTML = "";

    // Display only the latest five alerts.

    const recentAlerts = Array.isArray(alerts)
        ? alerts.slice(0, 5)
        : [];

    elements.alertCount.textContent =
        recentAlerts.length + " alerts";

    if (recentAlerts.length === 0) {

        elements.alertsList.innerHTML =
            "<p>No recent alerts.</p>";

        return;

    }

    recentAlerts.forEach(alert => {

        const item = document.createElement("div");

        item.className = "alert-item";

        const dot = document.createElement("span");

        dot.className = "alert-dot " +
            (["normal", "warning", "danger"].includes(alert.type)
                ? alert.type
                : "normal");

        const time = document.createElement("span");

        time.className = "alert-time";
        // status.sh sends epoch seconds; show them in the viewer's time zone.
        time.textContent = typeof alert.time === "number"
            ? new Date(alert.time * 1000).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" })
            : alert.time || "--:--";

        const message = document.createElement("span");

        message.textContent = alert.message || "System event";

        item.appendChild(dot);
        item.appendChild(time);
        item.appendChild(message);

        elements.alertsList.appendChild(item);

    });

}


// ==========================================
// 10. ADD MEASUREMENTS TO CHART HISTORY
// ==========================================

function addHistoryPoint(data) {

    // Real mode: status.json already has the last hour, one point per minute
    // as [time, cpu, ram, disk].
    if (data.history) {
        history = data.history.map(([time, cpu, ram, disk]) => ({
            time: new Date(time * 1000), cpu, ram, disk
        }));
        return;
    }

    history.push({

        time: new Date(),

        cpu: Number(data.cpu),
        ram: Number(data.ram),
        disk: Number(data.disk)

    });

    // Keep only the latest hour of samples.
    const oneHourAgo = Date.now() - 60 * 60 * 1000;

    history = history.filter(point =>
        point.time.getTime() >= oneHourAgo
    );

}


// ==========================================
// 11. DRAW THE MONITORING CHART
// ==========================================

function drawChart() {

    const canvas = elements.chart;

    const context = canvas.getContext("2d");

    const rect = canvas.getBoundingClientRect();

    const width = rect.width;
    const height = rect.height;

    if (!width || !height) {
        return;
    }

    const pixelRatio = window.devicePixelRatio || 1;

    canvas.width = width * pixelRatio;
    canvas.height = height * pixelRatio;

    context.setTransform(
        pixelRatio, 0, 0, pixelRatio, 0, 0
    );

    context.clearRect(0, 0, width, height);

    const left = 38;
    const right = width - 10;
    const top = 12;
    const bottom = height - 27;

    const chartWidth = right - left;
    const chartHeight = bottom - top;

    // Draw horizontal grid lines.

    context.font = "11px Arial";
    context.fillStyle = "#b6c9ed";
    context.strokeStyle = "#3a527c";
    context.lineWidth = 1;

    for (let value = 0; value <= 100; value += 25) {

        const y = bottom - (value / 100) * chartHeight;

        context.beginPath();
        context.moveTo(left, y);
        context.lineTo(right, y);
        context.stroke();

        context.fillText(value + "%", 2, y + 4);

    }

    if (history.length === 0) {
        return;
    }

    const series = [
        { key: "cpu", color: "#35b9f5" },
        { key: "ram", color: "#35d88a" },
        { key: "disk", color: "#a36aff" }
    ];

    series.forEach(item => {

        context.beginPath();

        context.strokeStyle = item.color;
        context.lineWidth = 3;
        context.lineJoin = "round";
        context.lineCap = "round";

        history.forEach((point, index) => {

            const x = history.length === 1
                ? left + chartWidth
                : left + (index / (history.length - 1)) * chartWidth;

            const value = Math.max(
                0,
                Math.min(100, point[item.key])
            );

            const y = bottom - (value / 100) * chartHeight;

            if (index === 0) {
                context.moveTo(x, y);
            } else {
                context.lineTo(x, y);
            }

        });

        context.stroke();

    });

}


// ==========================================
// 12. UPDATE THE WHOLE DASHBOARD
// ==========================================

function renderDashboard(data) {

    updateMetrics(data);

    // Use the server-provided mood unless the
    // user is previewing a mood in demo mode.

    const selectedMood =
        previewMood === "auto"
            ? data.mood
            : previewMood;

    updateMood(selectedMood);

    // In real mode, say exactly why the pet feels this way.
    if (previewMood === "auto" && data.reason) {
        elements.moodDescription.textContent = data.reason;
    }

    systemData = data;

    updatePrediction(data.prediction);

    updateAlerts(data.alerts);

    addHistoryPoint(data);

    drawChart();

}


// ==========================================
// 13. DEMONSTRATION MODE
// ==========================================

function generateDemoData() {

    // Simulate small changes in system metrics.

    systemData.cpu = Math.max(
        5,
        Math.min(95, systemData.cpu + (Math.random() * 12 - 6))
    );

    systemData.ram = Math.max(
        15,
        Math.min(95, systemData.ram + (Math.random() * 4 - 2))
    );

    systemData.disk = Math.max(
        10,
        Math.min(95, systemData.disk + (Math.random() * 0.5 - 0.25))
    );

    systemData.temperature = Math.max(
        30,
        Math.min(95, systemData.temperature + (Math.random() * 4 - 2))
    );

    // Keep the initial demonstration mood happy.
    // Use the preview selector to test all moods.

    return systemData;

}


// ==========================================
// 14. GET REAL DATA FROM THE API
// ==========================================

async function fetchRealData() {

    try {

        const response = await fetch(API_URL, {
            cache: "no-store"
        });

        if (!response.ok) {
            throw new Error("Unable to retrieve system data.");
        }

        const data = await response.json();

        // JSON structure (see status.sh):
        // time, cpu, ram, disk, temperature, mood, reason,
        // prediction, alerts, history

        renderDashboard(data);

        const age = Date.now() / 1000 - data.time;

        elements.connectionStatus.textContent =
            age > MAX_AGE_SECONDS ? "No new data" : "Live";

    } catch (error) {

        console.error("API connection error:", error);

        elements.connectionStatus.textContent =
            "Connection error";

    }

}


// ==========================================
// 15. DEMO OR REAL DATA
// ==========================================

function refreshDashboard() {

    if (DEMO_MODE) {

        const data = generateDemoData();

        renderDashboard(data);

        elements.connectionStatus.textContent =
            "Demo Mode";

    } else {

        fetchRealData();

    }

}


// ==========================================
// 16. MOOD PREVIEW
// ==========================================

elements.moodPreview.addEventListener("change", function () {

    previewMood = this.value;

    const moodToDisplay =
        previewMood === "auto"
            ? systemData.mood
            : previewMood;

    updateMood(moodToDisplay);

});


// ==========================================
// 17. START THE APPLICATION
// ==========================================

function startApplication() {

    // Draw the first dashboard immediately.

    refreshDashboard();

    // Update system information every five seconds.

    setInterval(refreshDashboard, UPDATE_INTERVAL);

}


// Start when the page is ready.

startApplication();


// Redraw the chart if the browser window changes size.

window.addEventListener("resize", drawChart);
