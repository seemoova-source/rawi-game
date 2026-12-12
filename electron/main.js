const { app, BrowserWindow, Menu, shell, screen } = require('electron');
const path = require('path');

function pickSize() {
  const override = process.env.RAWIVALLEY_WINDOW || '';
  const m = override.match(/^(\d{3,4})x(\d{3,4})$/);
  if (m) return { width: parseInt(m[1], 10), height: parseInt(m[2], 10) };

  // fit the screen: 90% of the work area, capped at 1280x720, kept at 16:9
  const area = screen.getPrimaryDisplay().workAreaSize;
  const maxW = Math.min(1280, Math.round(area.width * 0.9));
  const maxH = Math.min(720, Math.round(area.height * 0.9));
  let w = maxW;
  let h = Math.round(w * 9 / 16);
  if (h > maxH) {
    h = maxH;
    w = Math.round(h * 16 / 9);
  }
  w = Math.max(640, Math.min(w, area.width - 20));
  h = Math.max(360, Math.min(h, area.height - 20));
  return { width: w, height: h };
}

function createWindow() {
  const size = pickSize();

  const win = new BrowserWindow({
    width: size.width,
    height: size.height,
    useContentSize: true,
    minWidth: 640,
    minHeight: 360,
    center: true,
    backgroundColor: '#07060b',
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
  win.once('ready-to-show', () => {
    win.show();
    win.focus();
  });

  // the game is a fixed full-window canvas app: no scrollbars, no page overflow
  win.webContents.on('did-finish-load', () => {
    win.webContents.insertCSS(
      'html,body{overflow:hidden!important}' +
      '*{scrollbar-width:none!important;-ms-overflow-style:none!important}' +
      '::-webkit-scrollbar{width:0!important;height:0!important;display:none!important}'
    ).catch(() => {});
  });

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
