.pragma library

// The kit -> device-pixel mapping.
//
// `OmiAvatar.qml` paints one canvas frame by frame with these functions.
// Sharing it with omikomorebi means the effect draws exactly the same way the
// plugin does.

function ratio(dpr) {
  return dpr > 0 ? dpr : 1;
}

function cellSize(width, height, view, grid, dpr) {
  var vw = view[2], vh = view[3], k = ratio(dpr);
  return Math.max(1, Math.floor(Math.min(width / vw, height / vh) * grid * k + 1e-6)) / k;
}

function layout(width, height, view, grid, dpr) {
  var vw = view[2], vh = view[3], k = ratio(dpr);
  var cell = cellSize(width, height, view, grid, k);
  var s = cell / grid;
  return {
    s: s,
    cell: cell,
    dpr: k,
    ox: (width - vw * s) / 2 - view[0] * s,
    oy: (height - vh * s) / 2 - view[1] * s,
    px: width / 2,
    py: height
  };
}

function isHole(role) {
  return role === "hole";
}

function rect(r, l, o) {
  var sx = o && o.sx !== undefined ? o.sx : 1;
  var sy = o && o.sy !== undefined ? o.sy : 1;
  var grow = o && o.grow ? o.grow : 0;
  var rx = r.x - grow, ry = r.y - grow;
  var rw = r.w + grow * 2, rh = r.h + grow * 2;
  var k = ratio(l.dpr);
  var snap = function (v) { return Math.round(v * k + 1e-6) / k; };
  var x0 = snap(l.px + (rx * l.s + l.ox - l.px) * sx);
  var x1 = snap(l.px + ((rx + rw) * l.s + l.ox - l.px) * sx);
  var y0 = snap(l.py + (ry * l.s + l.oy - l.py) * sy);
  var y1 = snap(l.py + ((ry + rh) * l.s + l.oy - l.py) * sy);
  if (x1 <= x0) {
    if (r.role === "frame") x1 = x0 + 1 / k;
    else return null;
  }
  if (y1 <= y0) {
    if (r.role === "frame") y1 = y0 + 1 / k;
    else return null;
  }
  return [x0, y0, x1, y1];
}

if (typeof module !== "undefined") module.exports = {
  cellSize: cellSize,
  layout: layout,
  rect: rect,
  isHole: isHole
};
