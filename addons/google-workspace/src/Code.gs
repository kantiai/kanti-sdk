/**
 * Kanti Tiny Google Docs and Google Sheets Editor Add-on.
 * Reads selected paragraphs (Docs) or selected cell range (Sheets) and opens the
 * offline WebAssembly Kanti Tiny sidebar to speak or download a 24 kHz WAV directly in the browser.
 */
function onInstall(e) {
  onOpen(e);
}

function onOpen() {
  var ui = getActiveUi_();
  if (!ui) return;
  ui.createAddonMenu()
    .addItem("Open Kanti Tiny Voice Sidebar", "showKantiSidebar")
    .addToUi();
}

function getActiveUi_() {
  try { return DocumentApp.getUi(); } catch (_) {}
  try { return SpreadsheetApp.getUi(); } catch (_) {}
  return null;
}

function showKantiSidebar() {
  var ui = getActiveUi_();
  if (!ui) return;
  var html = HtmlService.createHtmlOutputFromFile("Sidebar")
    .setTitle("Kanti Tiny")
    .setWidth(320);
  ui.showSidebar(html);
}

function getSelectedText() {
  // Google Docs selection
  try {
    var doc = DocumentApp.getActiveDocument();
    if (doc) {
      var sel = doc.getSelection();
      if (sel) {
        var parts = [];
        var elements = sel.getRangeElements();
        for (var i = 0; i < elements.length; i++) {
          var el = elements[i];
          if (el.getElement().editAsText) {
            var txt = el.getElement().editAsText().getText();
            if (el.isPartial()) {
              txt = txt.substring(el.getStartOffset(), el.getEndOffsetInclusive() + 1);
            }
            if (txt && txt.trim()) parts.push(txt.trim());
          }
        }
        if (parts.length > 0) return parts.join(" ");
      }
      return doc.getBody().getText().trim().slice(0, 8000);
    }
  } catch (_) {}

  // Google Sheets selection
  try {
    var sheet = SpreadsheetApp.getActiveSheet();
    if (sheet) {
      var range = sheet.getActiveRange();
      if (range) {
        var rows = range.getDisplayValues();
        var lines = [];
        for (var r = 0; r < rows.length; r++) {
          var nonEmpty = rows[r].filter(function (v) { return String(v || "").trim() !== ""; });
          if (nonEmpty.length > 0) lines.push(nonEmpty.join(", ") + ".");
        }
        return lines.join(" ");
      }
    }
  } catch (_) {}

  return "";
}
