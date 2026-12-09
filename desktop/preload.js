/* The bridge the Mouth Band page sees as window.MouthBandDesktop. */
'use strict';
const { contextBridge, ipcRenderer } = require('electron');
const info = () => ipcRenderer.sendSync('mb-info');

contextBridge.exposeInMainWorld('MouthBandDesktop', {
  version: () => String(info().web),
  justUpdated: () => info().updated,
  checkUpdate: () => ipcRenderer.invoke('mb-check'),
  installUpdate: () => ipcRenderer.invoke('mb-install'),
  installApp: () => ipcRenderer.invoke('mb-install-app'),
  onUpdate: cb => ipcRenderer.on('mb-update', (e, ...a) => cb(...a)),
});
