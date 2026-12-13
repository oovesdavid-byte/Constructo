const { app, BrowserWindow, ipcMain } = require("electron");
const path = require("path");

let win;

function createWindow() {
    win = new BrowserWindow({
        width: 1366,
        height: 768,
        minWidth: 1024,
        minHeight: 600,
        backgroundColor: "#240909",
        title: "Constructo - Construction Management",
        webPreferences: {
            preload: path.join(__dirname, "preload.js"),
            contextIsolation: true,
            nodeIntegration: false,
        },
    });
    win.loadFile(path.join(__dirname, "index.html"));
}

app.whenReady().then(createWindow);
app.on("window-all-closed", () => { if (process.platform !== "darwin") app.quit(); });
app.on("activate", () => { if (BrowserWindow.getAllWindows().length === 0) createWindow(); });

ipcMain.handle("get-app-version", () => "1.0.0");
app.whenReady().then(() => app.dock?.setIcon(path.join(__dirname, "assets/icon.png")));

const { spawn } = require("child_process");
const backendDir = path.join(require("os").homedir(), "Constructo/constructo/backend");
let api;
app.whenReady().then(() => {
    if (!app.isPackaged) return; // start.sh already runs the API
    api = spawn(path.join(backendDir, ".venv/bin/python"), ["app.py"], { cwd: backendDir });
    api.on("error", console.error);
});
app.on("quit", () => api?.kill());
