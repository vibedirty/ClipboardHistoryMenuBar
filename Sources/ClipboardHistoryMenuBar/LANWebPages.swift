import Foundation

extension LANWebServer {
    func loginPageHTML(errorMessage: String? = nil) -> String {
        let errorBlock = errorMessage.map {
            """
            <p class="error">\($0.htmlEscaped)</p>
            """
        } ?? ""

        return """
        <!DOCTYPE html>
        <html lang="zh-CN">
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, viewport-fit=cover">
          <link rel="icon" type="image/png" href="/favicon.png">
          <title>剪贴板历史登录</title>
          <style>
            :root {
              color-scheme: light dark;
              --bg: #f2f2f7;
              --card: rgba(255, 255, 255, 0.8);
              --ink: #000000;
              --muted: #8e8e93;
              --accent: #007aff;
              --line: rgba(0, 0, 0, 0.1);
            }
            @media (prefers-color-scheme: dark) {
              :root {
                --bg: #000000;
                --card: rgba(28, 28, 30, 0.8);
                --ink: #ffffff;
                --muted: #8e8e93;
                --accent: #0a84ff;
                --line: rgba(255, 255, 255, 0.15);
              }
            }
            * { box-sizing: border-box; -webkit-tap-highlight-color: transparent; }
            body {
              margin: 0;
              min-height: 100vh;
              font-family: -apple-system, system-ui, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
              background-color: var(--bg);
              background-image:
                radial-gradient(at 0% 0%, rgba(0, 122, 255, 0.15) 0px, transparent 50%),
                radial-gradient(at 100% 100%, rgba(0, 122, 255, 0.1) 0px, transparent 50%);
              color: var(--ink);
              display: flex;
              align-items: center;
              justify-content: center;
              padding: 20px;
              overflow: hidden;
            }
            .panel {
              width: min(100%, 400px);
              background: var(--card);
              backdrop-filter: blur(20px) saturate(180%);
              -webkit-backdrop-filter: blur(20px) saturate(180%);
              border: 0.5px solid var(--line);
              border-radius: 32px;
              padding: 40px 32px;
              box-shadow: 0 20px 40px rgba(0, 0, 0, 0.1);
              animation: slideUp 0.6s cubic-bezier(0.23, 1, 0.32, 1);
            }
            @keyframes slideUp {
              from { opacity: 0; transform: translateY(20px) scale(0.95); }
              to { opacity: 1; transform: translateY(0) scale(1); }
            }
            h1 {
              margin: 0 0 12px;
              font-size: 28px;
              font-weight: 700;
              letter-spacing: -0.5px;
              text-align: center;
            }
            p {
              margin: 0 0 32px;
              color: var(--muted);
              line-height: 1.4;
              font-size: 15px;
              text-align: center;
            }
            .error {
              margin-bottom: 24px;
              border-radius: 12px;
              background: rgba(255, 59, 48, 0.1);
              color: #ff3b30;
              padding: 12px;
              font-size: 14px;
              text-align: center;
              border: 0.5px solid rgba(255, 59, 48, 0.2);
            }
            input {
              width: 100%;
              border: none;
              background: rgba(0, 0, 0, 0.05);
              border-radius: 14px;
              padding: 16px;
              font-size: 17px;
              margin-bottom: 20px;
              color: var(--ink);
              transition: background 0.2s;
            }
            @media (prefers-color-scheme: dark) {
              input { background: rgba(255, 255, 255, 0.1); }
            }
            input:focus {
              outline: none;
              background: rgba(0, 0, 0, 0.08);
            }
            button {
              width: 100%;
              border: 0;
              border-radius: 14px;
              background: var(--accent);
              color: white;
              font-size: 17px;
              font-weight: 600;
              padding: 16px;
              cursor: pointer;
              transition: transform 0.2s, filter 0.2s;
            }
            button:active {
              transform: scale(0.97);
              filter: brightness(0.9);
            }
          </style>
        </head>
        <body>
          <main class="panel">
            <h1>剪贴板历史</h1>
            <p>请输入访问口令以继续</p>
            \(errorBlock)
            <form method="post" action="/login">
              <input type="password" name="password" placeholder="访问口令" autofocus autocomplete="current-password">
              <button type="submit">进入页面</button>
            </form>
          </main>
        </body>
        </html>
        """
    }

    func appPageHTML() -> String {
        """
        <!DOCTYPE html>
        <html lang="zh-CN">
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, viewport-fit=cover">
          <link rel="icon" type="image/png" href="/favicon.png">
          <title>剪贴板历史</title>
          <style>
            :root {
              color-scheme: light dark;
              --bg: #f2f2f7;
              --card-bg: rgba(255, 255, 255, 0.7);
              --item-bg: rgba(255, 255, 255, 0.9);
              --ink: #000000;
              --muted: #8e8e93;
              --accent: #007aff;
              --line: rgba(0, 0, 0, 0.05);
              --sheet-bg: rgba(255, 255, 255, 0.95);
            }
            @media (prefers-color-scheme: dark) {
              :root {
                --bg: #000000;
                --card-bg: rgba(28, 28, 30, 0.7);
                --item-bg: rgba(44, 44, 46, 0.8);
                --ink: #ffffff;
                --muted: #8e8e93;
                --accent: #0a84ff;
                --line: rgba(255, 255, 255, 0.1);
                --sheet-bg: rgba(28, 28, 30, 0.95);
              }
            }
            * { box-sizing: border-box; -webkit-tap-highlight-color: transparent; }
            [hidden] { display: none !important; }
            body {
              margin: 0;
              min-height: 100vh;
              font-family: -apple-system, system-ui, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
              color: var(--ink);
              background-color: var(--bg);
              background-image:
                radial-gradient(at 0% 0%, rgba(0, 122, 255, 0.1) 0px, transparent 40%),
                radial-gradient(at 100% 0%, rgba(255, 149, 0, 0.05) 0px, transparent 40%);
              background-attachment: fixed;
              -webkit-font-smoothing: antialiased;
            }
            body.modal-open {
              overflow: hidden;
            }
            .shell {
              width: min(100%, 800px);
              margin: 0 auto;
              padding: 20px 16px max(40px, env(safe-area-inset-bottom));
            }
            .toolbar {
              display: flex;
              align-items: center;
              gap: 12px;
              margin-bottom: 24px;
            }
            .toolbar .summary {
              flex: 1;
              font-size: 14px;
              font-weight: 500;
              color: var(--muted);
              background: var(--card-bg);
              backdrop-filter: blur(20px) saturate(180%);
              -webkit-backdrop-filter: blur(20px) saturate(180%);
              padding: 12px 18px;
              border-radius: 20px;
              border: 0.5px solid var(--line);
              white-space: nowrap;
              overflow: hidden;
              text-overflow: ellipsis;
            }
            button, .button {
              border: 0.5px solid var(--line);
              background: var(--item-bg);
              color: var(--ink);
              border-radius: 14px;
              padding: 0 16px;
              min-height: 44px;
              font-size: 15px;
              font-weight: 600;
              cursor: pointer;
              transition: transform 0.2s cubic-bezier(0.33, 1, 0.68, 1), background 0.2s, opacity 0.2s;
              display: inline-flex;
              align-items: center;
              justify-content: center;
            }
            button:active {
              transform: scale(0.96);
              opacity: 0.8;
            }
            button.primary {
              background: var(--accent);
              color: white;
              border: none;
            }
            .icon-button {
              width: 44px;
              padding: 0;
              font-size: 20px;
            }
            .icon-button.active {
              color: #ffcc00;
            }
            .composer {
              background: var(--card-bg);
              backdrop-filter: blur(20px) saturate(180%);
              -webkit-backdrop-filter: blur(20px) saturate(180%);
              border: 0.5px solid var(--line);
              border-radius: 24px;
              padding: 20px;
              margin-bottom: 24px;
              box-shadow: 0 10px 30px rgba(0,0,0,0.05);
            }
            .tabs {
              display: grid;
              grid-template-columns: 1fr 1fr;
              gap: 4px;
              padding: 3px;
              background: rgba(0,0,0,0.05);
              border-radius: 12px;
              margin-bottom: 20px;
            }
            @media (prefers-color-scheme: dark) {
              .tabs { background: rgba(255,255,255,0.1); }
            }
            .tab {
              min-height: 32px;
              border-radius: 9px;
              border: none;
              background: transparent;
              font-size: 13px;
              font-weight: 600;
              color: var(--muted);
            }
            .tab.active {
              background: var(--item-bg);
              color: var(--ink);
              box-shadow: 0 2px 8px rgba(0,0,0,0.1);
            }
            textarea {
              width: 100%;
              min-height: 120px;
              border: none;
              background: rgba(0,0,0,0.03);
              border-radius: 16px;
              padding: 16px;
              font-size: 16px;
              resize: none;
              font-family: inherit;
              color: var(--ink);
              margin-bottom: 16px;
              transition: background 0.2s;
            }
            @media (prefers-color-scheme: dark) {
              textarea { background: rgba(255,255,255,0.05); }
            }
            textarea:focus {
              outline: none;
              background: rgba(0,0,0,0.06);
            }
            .composer-actions {
              display: flex;
              justify-content: flex-end;
            }
            input[type="file"] {
              width: 100%;
              border: 1px dashed var(--line);
              border-radius: 16px;
              padding: 30px 20px;
              background: rgba(0,0,0,0.02);
              margin-bottom: 16px;
              text-align: center;
            }
            .list {
              display: grid;
              gap: 12px;
            }
            .item {
              background: var(--item-bg);
              border-radius: 20px;
              padding: 16px;
              display: grid;
              gap: 12px;
              border: 0.5px solid var(--line);
              transition: transform 0.2s cubic-bezier(0.33, 1, 0.68, 1), box-shadow 0.2s;
              cursor: pointer;
              position: relative;
            }
            .item:active {
              transform: scale(0.98);
              box-shadow: 0 4px 12px rgba(0,0,0,0.08);
            }
            .item-header {
              display: flex;
              justify-content: space-between;
              align-items: center;
              min-height: 28px;
            }
            .item-actions {
              display: flex;
              gap: 8px;
              align-items: center;
            }
            .ghost-button {
              min-height: 28px;
              padding: 0 10px;
              border-radius: 10px;
              font-size: 12px;
              font-weight: 600;
              background: rgba(0,0,0,0.05);
              color: var(--accent);
            }
            @media (prefers-color-scheme: dark) {
              .ghost-button { background: rgba(255,255,255,0.1); }
            }
            .delete-button {
              width: 28px;
              height: 28px;
              min-height: 28px;
              padding: 0;
              border-radius: 50%;
              font-size: 14px;
              color: var(--muted);
              display: flex;
              align-items: center;
              justify-content: center;
              background: rgba(0,0,0,0.03);
            }
            .favorite-button {
              width: 28px;
              height: 28px;
              min-height: 28px;
              padding: 0;
              border-radius: 50%;
              font-size: 16px;
              color: var(--muted);
              display: flex;
              align-items: center;
              justify-content: center;
              background: rgba(0,0,0,0.03);
            }
            .favorite-button.active {
              color: #ffcc00;
            }
            .chips {
              display: flex;
              gap: 8px;
              align-items: center;
            }
            .chip {
              padding: 4px 10px;
              background: rgba(0,0,0,0.05);
              border-radius: 20px;
              font-size: 11px;
              font-weight: 500;
              color: var(--muted);
              transition: opacity 0.2s ease;
            }
            @media (prefers-color-scheme: dark) {
              .chip { background: rgba(255,255,255,0.1); }
            }
            .feedback-container {
              display: inline-flex;
              gap: 6px;
              position: relative;
              width: 50px;
              height: 20px;
            }
            .feedback-label {
              opacity: 0;
              visibility: hidden;
              transform: translateX(-10px);
              transition: all 0.3s cubic-bezier(0.32, 0.72, 0, 1);
              white-space: nowrap;
              position: absolute;
              left: 0;
              top: 0;
            }
            .feedback-label.success { background: #34c759; color: white; border: none; }
            .feedback-label.error { background: #ff3b30; color: white; border: none; }

            .item.copied .feedback-label.success,
            .item.copy-failed .feedback-label.error,
            .modal-sheet.copied .feedback-label.success,
            .modal-sheet.copy-failed .feedback-label.error {
              opacity: 1;
              visibility: visible;
              transform: translateX(0);
            }

            .text-box {
              font-size: 15px;
              line-height: 1.5;
              color: var(--ink);
              display: -webkit-box;
              -webkit-box-orient: vertical;
              -webkit-line-clamp: 3;
              overflow: hidden;
              word-break: break-all;
              pointer-events: none; /* 点击穿透到 item */
            }
            .image-box {
              border-radius: 12px;
              overflow: hidden;
              border: 0.5px solid var(--line);
              background: rgba(0,0,0,0.03);
              pointer-events: none; /* 点击穿透到 item */
            }
            .image-box img {
              width: 100%;
              display: block;
              max-height: 300px;
              object-fit: cover;
            }
            .status {
              margin-bottom: 16px;
              padding: 10px 14px;
              border-radius: 12px;
              font-size: 13px;
              font-weight: 500;
              text-align: center;
              animation: fadeIn 0.3s ease;
            }
            @keyframes fadeIn { from { opacity: 0; } to { opacity: 1; } }
            .empty {
              padding: 60px 20px;
              text-align: center;
              color: var(--muted);
              font-size: 15px;
            }
            .modal-backdrop {
              position: fixed;
              inset: 0;
              background: rgba(0, 0, 0, 0.4);
              backdrop-filter: blur(0px);
              -webkit-backdrop-filter: blur(0px);
              display: flex;
              align-items: flex-end;
              justify-content: center;
              z-index: 1000;
              opacity: 0;
              visibility: hidden;
              transition: opacity 0.4s cubic-bezier(0.32, 0.72, 0, 1), visibility 0.4s;
            }
            .modal-backdrop.show {
              opacity: 1;
              visibility: visible;
              backdrop-filter: blur(12px);
              -webkit-backdrop-filter: blur(12px);
            }
            .modal-sheet {
              width: min(100%, 800px);
              background: var(--sheet-bg);
              border-radius: 32px 32px 0 0;
              box-shadow: 0 -10px 40px rgba(0,0,0,0.2);
              transform: translateY(100%);
              transition: transform 0.5s cubic-bezier(0.32, 0.72, 0, 1);
              display: flex;
              flex-direction: column;
              max-height: 92vh;
              padding-bottom: env(safe-area-inset-bottom);
            }
            .modal-backdrop.show .modal-sheet {
              transform: translateY(0);
            }
            .modal-grabber {
              width: 36px;
              height: 5px;
              border-radius: 2.5px;
              background: rgba(0,0,0,0.1);
              margin: 10px auto;
              flex-shrink: 0;
            }
            @media (prefers-color-scheme: dark) {
              .modal-grabber { background: rgba(255,255,255,0.2); }
            }
            .modal-header {
              display: flex;
              align-items: center;
              justify-content: space-between;
              padding: 0 20px 16px;
            }
            .modal-body {
              padding: 0 20px 32px;
              overflow-y: auto;
              -webkit-overflow-scrolling: touch;
            }
            .modal-text {
              white-space: pre-wrap;
              word-break: break-all;
              font-size: 17px;
              line-height: 1.6;
              user-select: text;
              color: var(--ink);
            }
            .modal-image-box {
              border-radius: 20px;
              overflow: hidden;
              border: 0.5px solid var(--line);
              background: rgba(0,0,0,0.02);
            }
            .modal-image-box img {
              display: block;
              width: 100%;
              height: auto;
            }
            .modal-close {
              width: 30px;
              height: 30px;
              min-height: 30px;
              border-radius: 50%;
              background: rgba(0,0,0,0.05);
              font-size: 14px;
              padding: 0;
            }
            @media (prefers-color-scheme: dark) {
              .modal-close { background: rgba(255,255,255,0.1); }
              .delete-button,
              .favorite-button { background: rgba(255,255,255,0.1); }
            }
          </style>
        </head>
        <body>
          <div class="shell">
            <header class="toolbar">
              <div class="summary" id="summary">同步中…</div>
              <button class="icon-button" id="favoriteViewButton" title="查看收藏">★</button>
              <button class="icon-button" id="refreshButton" title="刷新">↺</button>
              <form method="post" action="/logout">
                <button type="submit">退出</button>
              </form>
            </header>

            <section class="composer">
              <div class="tabs">
                <button class="tab active" id="tabText">文本</button>
                <button class="tab" id="tabImage">图片</button>
              </div>

              <div id="statusBanner" class="status" hidden></div>

              <div id="textPanel">
                <textarea id="textInput" placeholder="在此输入要同步的文本..."></textarea>
                <div class="composer-actions">
                  <button class="primary" id="submitTextButton">同步文本</button>
                </div>
              </div>

              <div id="imagePanel" hidden>
                <input id="imageInput" type="file" accept="image/*">
                <div class="composer-actions">
                  <button class="primary" id="submitImageButton">上传图片</button>
                </div>
              </div>
            </section>

            <main class="list" id="historyList">
              <div class="empty">暂无历史记录</div>
            </main>
          </div>

          <div class="modal-backdrop" id="detailModal">
            <div class="modal-sheet" role="dialog">
              <div class="modal-grabber"></div>
              <div class="modal-header">
                <div class="chips">
                  <span class="chip" id="detailModalTime"></span>
                  <div class="feedback-container">
                    <span class="chip feedback-label success">已复制</span>
                    <span class="chip feedback-label error">失败</span>
                  </div>
                </div>
                <div class="item-actions">
                  <button class="favorite-button" id="detailModalFavoriteButton" title="收藏">☆</button>
                  <button class="ghost-button" id="detailModalCopyButton">复制</button>
                  <button class="modal-close" id="detailModalCloseButton">✕</button>
                </div>
              </div>
              <div class="modal-body">
                <div class="modal-text" id="detailModalText"></div>
                <div class="modal-image-box" id="detailModalImageBox" hidden>
                  <img id="detailModalImage">
                </div>
              </div>
            </div>
          </div>

          <script>
            const state = {
              mode: "text",
              listMode: "all",
              items: [],
              copiedItemID: null,
              failedCopyItemID: null,
              deletingItemID: null,
              detailItemID: null,
              detailCopied: false,
              detailCopyFailed: false
            };

            const summary = document.getElementById("summary");
            const historyList = document.getElementById("historyList");
            const favoriteViewButton = document.getElementById("favoriteViewButton");
            const refreshButton = document.getElementById("refreshButton");
            const statusBanner = document.getElementById("statusBanner");
            const tabText = document.getElementById("tabText");
            const tabImage = document.getElementById("tabImage");
            const textPanel = document.getElementById("textPanel");
            const imagePanel = document.getElementById("imagePanel");
            const textInput = document.getElementById("textInput");
            const imageInput = document.getElementById("imageInput");
            const submitTextButton = document.getElementById("submitTextButton");
            const submitImageButton = document.getElementById("submitImageButton");
            const detailModal = document.getElementById("detailModal");
            const detailModalTime = document.getElementById("detailModalTime");
            const detailModalText = document.getElementById("detailModalText");
            const detailModalImageBox = document.getElementById("detailModalImageBox");
            const detailModalImage = document.getElementById("detailModalImage");
            const detailModalCopied = document.getElementById("detailModalCopied");
            const detailModalCopyFailed = document.getElementById("detailModalCopyFailed");
            const detailModalFavoriteButton = document.getElementById("detailModalFavoriteButton");
            const detailModalCopyButton = document.getElementById("detailModalCopyButton");
            const detailModalCloseButton = document.getElementById("detailModalCloseButton");
            let copyFeedbackTimer = null;
            let detailCopyFeedbackTimer = null;

            function setMode(mode) {
              state.mode = mode;
              const isText = mode === "text";
              tabText.classList.toggle("active", isText);
              tabImage.classList.toggle("active", !isText);
              textPanel.hidden = !isText;
              imagePanel.hidden = isText;
            }

            function visibleItems() {
              return state.listMode === "favorites" ? state.items.filter(item => item.isFavorite) : state.items;
            }

            function setListMode(mode) {
              state.listMode = mode;
              const showingFavorites = mode === "favorites";
              favoriteViewButton.classList.toggle("active", showingFavorites);
              favoriteViewButton.textContent = showingFavorites ? "☰" : "★";
              favoriteViewButton.title = showingFavorites ? "查看普通列表" : "查看收藏";
              renderList();
            }

            function showStatus(message, isError = false) {
              if (!message) {
                statusBanner.hidden = true;
                return;
              }
              statusBanner.hidden = false;
              statusBanner.textContent = message;
              statusBanner.style.background = isError ? "rgba(255, 59, 48, 0.1)" : "rgba(52, 199, 89, 0.1)";
              statusBanner.style.color = isError ? "#ff3b30" : "#34c759";
              setTimeout(() => { statusBanner.hidden = true; }, 3000);
            }

            function escapeHTML(value) {
              return value.replace(/[&<>"']/g, m => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":"&#39;"}[m]));
            }

            function legacyCopyText(content) {
              const textarea = document.createElement("textarea");
              textarea.value = content;
              textarea.setAttribute("readonly", "");
              textarea.style.position = "fixed";
              textarea.style.top = "-9999px";
              textarea.style.left = "-9999px";
              textarea.style.opacity = "0";
              document.body.appendChild(textarea);

              const selection = window.getSelection();
              const selectedRange = selection && selection.rangeCount > 0 ? selection.getRangeAt(0) : null;

              textarea.focus();
              textarea.select();
              textarea.setSelectionRange(0, textarea.value.length);

              const copied = typeof document.execCommand === "function" && document.execCommand("copy");
              document.body.removeChild(textarea);

              if (selection) {
                selection.removeAllRanges();
                if (selectedRange) selection.addRange(selectedRange);
              }

              if (!copied) throw new Error("legacy_copy_failed");
            }

            async function copyText(content) {
              if (navigator.clipboard && window.isSecureContext) {
                await navigator.clipboard.writeText(content);
                return;
              }

              legacyCopyText(content);
            }

            function fullImageURL(item) {
              return new URL(item.imageURL, window.location.origin).toString();
            }

            async function copyImage(item) {
              const imageURL = fullImageURL(item);

              if (navigator.clipboard && window.ClipboardItem && window.isSecureContext) {
                try {
                  const res = await fetch(imageURL);
                  const blob = await res.blob();
                  await navigator.clipboard.write([new ClipboardItem({ [blob.type]: blob })]);
                  return { mode: "image" };
                } catch (error) {
                  await copyText(imageURL);
                  return { mode: "url", reason: error };
                }
              }

              await copyText(imageURL);
              return { mode: "url" };
            }

            function copyErrorMessage(error, item) {
              if (error && error.name === "NotAllowedError") {
                return "浏览器阻止了复制，请检查剪贴板权限。";
              }

              if (error && error.message === "image_url_fallback_failed") {
                return "图片复制失败，链接回退也失败了。";
              }

              if (error && error.message === "legacy_copy_failed") {
                return "当前浏览器不支持该复制方式。";
              }

              return item.kind === "image" ? "图片复制失败" : "复制失败，请重试。";
            }

            function renderList() {
              const items = visibleItems();
              const emptyText = state.listMode === "favorites" ? "暂无收藏记录" : "暂无历史记录";
              if (items.length === 0) {
                summary.textContent = emptyText;
                historyList.innerHTML = `<div class="empty">${emptyText}</div>`;
                return;
              }

              summary.textContent = state.listMode === "favorites" ? `收藏 ${items.length} 条` : `共 ${items.length} 条记录`;
              historyList.innerHTML = items.map(item => {
                const previewText = escapeHTML((item.textContent || item.detail || "").replace(/\\s+/g, " ").trim());
                const action = item.kind === "image" ? "expand" : "copy";
                const classes = ["item"];
                if (state.copiedItemID === item.id) classes.push("copied");
                if (state.failedCopyItemID === item.id) classes.push("copy-failed");
                const favoriteTitle = item.isFavorite ? "取消收藏" : "收藏";

                return `
                  <article class="${classes.join(" ")}" data-action="${action}" data-item-id="${item.id}">
                    <div class="item-header">
                      <div class="chips">
                        <span class="chip date">${item.updatedAt}</span>
                        <div class="feedback-container">
                          <span class="chip feedback-label success">已复制</span>
                          <span class="chip feedback-label error">失败</span>
                        </div>
                      </div>
                      <div class="item-actions">
                        <button class="favorite-button ${item.isFavorite ? "active" : ""}" data-action="favorite" data-item-id="${item.id}" title="${favoriteTitle}">${item.isFavorite ? "★" : "☆"}</button>
                        <button class="ghost-button" data-action="expand" data-item-id="${item.id}">展开</button>
                        <button class="delete-button" data-action="delete" data-item-id="${item.id}">✕</button>
                      </div>
                    </div>
                    ${item.kind === "image" && item.imageURL ?
                      `<div class="image-box"><img src="${item.imageURL}"></div>` :
                      `<div class="text-box">${previewText}</div>`}
                  </article>
                `;
              }).join("");
            }

            function openDetail(itemID) {
              const item = state.items.find(i => i.id === itemID);
              if (!item) return;
              state.detailItemID = itemID;

              const sheet = detailModal.querySelector(".modal-sheet");
              sheet.classList.remove("copied", "copy-failed");

              detailModalTime.textContent = item.updatedAt;
              detailModalFavoriteButton.textContent = item.isFavorite ? "★" : "☆";
              detailModalFavoriteButton.title = item.isFavorite ? "取消收藏" : "收藏";
              detailModalFavoriteButton.classList.toggle("active", item.isFavorite);
              if (item.kind === "image" && item.imageURL) {
                detailModalText.hidden = true;
                detailModalImageBox.hidden = false;
                detailModalImage.src = item.imageURL;
                detailModalCopyButton.hidden = false;
                detailModalCopyButton.textContent = "复制图片";
              } else {
                detailModalText.hidden = false;
                detailModalImageBox.hidden = true;
                detailModalText.textContent = item.textContent || item.detail || "";
                detailModalCopyButton.hidden = false;
                detailModalCopyButton.textContent = "复制";
              }

              document.body.classList.add("modal-open");
              detailModal.classList.add("show");
            }

            function closeDetail() {
              detailModal.classList.remove("show");
              document.body.classList.remove("modal-open");
              state.detailItemID = null;
            }

            async function copyItem(item, isDetail = false) {
              if (!item) return;

              try {
                const content = item.textContent || item.detail || "";
                let copiedResult = { mode: "text" };
                if (item.kind === "image" && item.imageURL) {
                  copiedResult = await copyImage(item);
                } else {
                  await copyText(content);
                }

                if (copiedResult.mode === "url") {
                  showStatus("图片复制受限，已回退为复制图片完整链接。");
                }

                if (isDetail) {
                  const sheet = detailModal.querySelector(".modal-sheet");
                  sheet.classList.add("copied");
                  setTimeout(() => sheet.classList.remove("copied"), 1500);
                } else {
                  state.copiedItemID = item.id;
                  renderList();
                  setTimeout(() => { state.copiedItemID = null; renderList(); }, 1500);
                }
              } catch (e) {
                showStatus(copyErrorMessage(e, item), true);

                if (isDetail) {
                  const sheet = detailModal.querySelector(".modal-sheet");
                  sheet.classList.add("copy-failed");
                  setTimeout(() => sheet.classList.remove("copy-failed"), 1500);
                } else {
                  state.failedCopyItemID = item.id;
                  renderList();
                  setTimeout(() => { state.failedCopyItemID = null; renderList(); }, 1500);
                }
              }
            }

            async function deleteItem(id) {
              try {
                const res = await fetch("/api/items/delete", {
                  method: "POST",
                  headers: { "Content-Type": "application/json" },
                  body: JSON.stringify({ id })
                });
                if (res.ok) {
                  if (state.detailItemID === id) closeDetail();
                  await loadItems();
                }
              } catch (e) { showStatus("删除失败", true); }
            }

            async function toggleFavorite(id) {
              const item = state.items.find(i => i.id === id);
              if (!item) return;

              try {
                const res = await fetch("/api/items/favorite", {
                  method: "POST",
                  headers: { "Content-Type": "application/json" },
                  body: JSON.stringify({ id, isFavorite: !item.isFavorite })
                });
                if (!res.ok) {
                  showStatus("收藏更新失败", true);
                  return;
                }

                item.isFavorite = !item.isFavorite;
                if (state.detailItemID === id) {
                  if (state.listMode === "favorites" && !item.isFavorite) {
                    closeDetail();
                  } else {
                    detailModalFavoriteButton.textContent = item.isFavorite ? "★" : "☆";
                    detailModalFavoriteButton.title = item.isFavorite ? "取消收藏" : "收藏";
                    detailModalFavoriteButton.classList.toggle("active", item.isFavorite);
                  }
                }
                renderList();
              } catch (e) { showStatus("收藏更新失败", true); }
            }

            async function loadItems() {
              try {
                const res = await fetch("/api/items");
                if (res.status === 401) return window.location.reload();
                state.items = await res.json();
                renderList();
              } catch (e) { showStatus("加载失败", true); }
            }

            async function submitText() {
              const text = textInput.value.trim();
              if (!text) return;
              try {
                const res = await fetch("/api/items/text", {
                  method: "POST",
                  headers: { "Content-Type": "application/json" },
                  body: JSON.stringify({ text })
                });
                if (res.ok) {
                  textInput.value = "";
                  await loadItems();
                }
              } catch (e) { showStatus("同步失败", true); }
            }

            async function submitImage() {
              const file = imageInput.files[0];
              if (!file) return;
              try {
                const reader = new FileReader();
                reader.onload = async () => {
                  const res = await fetch("/api/items/image", {
                    method: "POST",
                    headers: { "Content-Type": "application/json" },
                    body: JSON.stringify({
                      fileName: file.name,
                      mimeType: file.type,
                      base64Data: reader.result.split(",")[1]
                    })
                  });
                  if (res.ok) {
                    imageInput.value = "";
                    await loadItems();
                  }
                };
                reader.readAsDataURL(file);
              } catch (e) { showStatus("上传失败", true); }
            }

            historyList.addEventListener("click", e => {
              const btn = e.target.closest("[data-action]");
              if (!btn) return;
              const action = btn.dataset.action;
              const id = btn.dataset.itemId;
              const item = state.items.find(i => i.id === id);
              if (action === "delete") deleteItem(id);
              else if (action === "favorite") toggleFavorite(id);
              else if (action === "expand") openDetail(id);
              else if (action === "copy") copyItem(item);
            });

            detailModal.addEventListener("click", e => e.target === detailModal && closeDetail());
            detailModalFavoriteButton.addEventListener("click", () => toggleFavorite(state.detailItemID));
            detailModalCopyButton.addEventListener("click", () => copyItem(state.items.find(i => i.id === state.detailItemID), true));
            detailModalCloseButton.addEventListener("click", closeDetail);
            tabText.addEventListener("click", () => setMode("text"));
            tabImage.addEventListener("click", () => setMode("image"));
            favoriteViewButton.addEventListener("click", () => setListMode(state.listMode === "favorites" ? "all" : "favorites"));
            refreshButton.addEventListener("click", loadItems);
            submitTextButton.addEventListener("click", submitText);
            submitImageButton.addEventListener("click", submitImage);

            loadItems();
          </script>
        </body>
        </html>
        """
    }
}
