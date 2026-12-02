(function() {
  const OrigWebSocket = window.WebSocket;
  window.WebSocket = function(url, protocols) {
    const targetPort = document.documentElement.dataset.ncalayerPort;
    if (targetPort && typeof url === "string") {
      url = url.replace("127.0.0.1:13579", "127.0.0.1:" + targetPort)
               .replace("localhost:13579", "localhost:" + targetPort);
    }
    return protocols !== undefined ? new OrigWebSocket(url, protocols) : new OrigWebSocket(url);
  };
  window.WebSocket.prototype = OrigWebSocket.prototype;
  window.WebSocket.CONNECTING = OrigWebSocket.CONNECTING;
  window.WebSocket.OPEN = OrigWebSocket.OPEN;
  window.WebSocket.CLOSING = OrigWebSocket.CLOSING;
  window.WebSocket.CLOSED = OrigWebSocket.CLOSED;
})();
