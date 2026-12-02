chrome.storage.managed.get("port", (res) => {
  if (res && res.port) {
    document.documentElement.dataset.ncalayerPort = res.port;
  }
});
