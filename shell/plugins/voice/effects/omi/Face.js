.pragma library

// Ghostmi's diamond mouth: when it is allowed to show.
//
// For Omi the talking mouth is a QML-drawn bar (OmiAvatar), so Face.js is
// minimal here — it exists for symmetry with omikomorebi and future Ghostmi
// support. Omi never shows the diamond mouth.

function hideMouth(o) {
  return false;
}

function hoverLook(o) {
  return false;
}

function showDiamond(o) {
  return false;
}

if (typeof module !== "undefined") module.exports = {
  hideMouth: hideMouth,
  hoverLook: hoverLook,
  showDiamond: showDiamond
};
