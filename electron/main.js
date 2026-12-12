const { app, BrowserWindow, Menu, shell } = require('electron');
const path = require('path');

function createWindow() {
  let w = 1280, h = 720;
  const size = process.env.RAWIVALLEY_WINDOW || '';
  const m = size.match(/^(\d{3,4})x(\d{3,4})$/);
  if (m) { w = parseInt(m[1], 10); h = parseInt(m[2], 10); }

  const win = new BrowserWindow({
    width: w,
    height: h,
    useContentSize: true,
    minWidth: 900,
    minHeight: 520,
    backgroundColor: '#0a0910',
    title: 'الراوي · وادي السراج',
    autoHideMenuBar: true,
    icon: path.join(__dirname, 'icon.ico'),
    show: false,
    webPreferences: {
      contextIsolation: true,
      nodeIntegration: false,
      backgroundThrottling: false
    }
  });
  Menu.setApplicationMenu(null);
  win.loadFile(path.join(__dirname, 'game', 'index.html'));
  win.once('ready-to-show', () => { win.show(); win.focus(); });
  win.webContents.setWindowOpenHandler(({ url }) => {
    if (url.startsWith('http')) shell.openExternal(url);
    return { action: 'deny' };
  });
  win.webContents.on('will-navigate', (e, url) => {
    if (!url.startsWith('file://')) e.preventDefault();
  });
  win.webContents.on('before-input-event', (e, input) => {
    if (input.type === 'keyDown' && input.key === 'F11') {
      win.setFullScreen(!win.isFullScreen());
    }
    if (input.type === 'keyDown' && input.key === 'Escape' && win.isFullScreen()) {
      win.setFullScreen(false);
    }
  });
}

app.whenReady().then(createWindow);
app.on('window-all-closed', () => app.quit());
