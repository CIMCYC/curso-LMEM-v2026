// From the dose to the 0 or 1 of a patient, in three panels.
// Left: the straight line of the model gives the log-odds of the dose of the
// slider. Centre: the logistic function turns those log-odds into p. Right:
// the 0 or 1 of that patient comes out of a Bernoulli with that p.
// The two coefficients of the line come from R, in data-b0 and data-b1 of the div.
(function () {
  "use strict";
  var NS = "http://www.w3.org/2000/svg";
  var root = document.getElementById("bernoulli-widget");
  var b0 = Number(root.getAttribute("data-b0")), b1 = Number(root.getAttribute("data-b1"));
  var slider = document.getElementById("bnw-dose");
  var MAX_DOSE = 40;

  // the plot area, the same in the three panels (SVG units)
  var LEFT = 50, RIGHT = 244, BOTTOM = 200, TOP = 30, TICK = 4;
  function plogis(x) { return 1 / (1 + Math.exp(-x)); }
  function logOdds(dose) { return b0 + b1 * dose; }

  // the range of the log-odds between 0 and 40 mg, with some air at both ends
  var lowest = Math.min(logOdds(0), logOdds(MAX_DOSE));
  var highest = Math.max(logOdds(0), logOdds(MAX_DOSE));
  var air = 0.08 * (highest - lowest);
  lowest -= air;
  highest += air;

  // the scales. The probability scale is shared by the centre and the right
  // panel: the bar of the 1 is as high as the point
  function xDose(dose) { return LEFT + (dose + 2) / (MAX_DOSE + 4) * (RIGHT - LEFT); }
  function yLogit(value) { return BOTTOM - (value - lowest) / (highest - lowest) * (BOTTOM - TOP); }
  function yProb(p) { return BOTTOM - (p + 0.06) / 1.12 * (BOTTOM - TOP); }
  function xOutcome(outcome) { return LEFT + (0.3 + 0.4 * outcome) * (RIGHT - LEFT); }

  function svg(tag, attributes, text) {
    var node = document.createElementNS(NS, tag), name;
    for (name in attributes) { node.setAttribute(name, attributes[name]); }
    if (text !== undefined) { node.textContent = text; }
    return node;
  }
  function set(id, attributes) {
    var node = document.getElementById(id), name;
    for (name in attributes) { node.setAttribute(name, attributes[name]); }
    return node;
  }

  // ticks and their labels
  function yTick(group, y, label) {
    group.appendChild(svg("line", { x1: LEFT - TICK, x2: LEFT, y1: y, y2: y }));
    group.appendChild(svg("text", { x: LEFT - TICK - 3, y: y + 4.2, "text-anchor": "end" }, label));
  }
  function xTick(group, x, label) {
    group.appendChild(svg("line", { x1: x, x2: x, y1: BOTTOM, y2: BOTTOM + TICK }));
    group.appendChild(svg("text", { x: x, y: BOTTOM + TICK + 13, "text-anchor": "middle" }, label));
  }
  var ticksLogit = document.getElementById("bnw-ticks-logit");
  var ticksProb = document.getElementById("bnw-ticks-prob");
  var ticksOutcome = document.getElementById("bnw-ticks-outcome");
  var value, dose;
  for (value = Math.ceil(lowest); value <= Math.floor(highest); value += 1) {
    yTick(ticksLogit, yLogit(value), String(value));
  }
  [0, 0.5, 1].forEach(function (p) {
    yTick(ticksProb, yProb(p), p.toFixed(1));
    yTick(ticksOutcome, yProb(p), p.toFixed(1));
  });
  for (dose = 0; dose <= MAX_DOSE; dose += 10) {
    xTick(ticksLogit, xDose(dose), String(dose));
    xTick(ticksProb, xDose(dose), String(dose));
  }
  [0, 1].forEach(function (outcome) { xTick(ticksOutcome, xOutcome(outcome), String(outcome)); });

  // the straight line (log-odds) and the curve (probability) from 0 to 40 mg
  var line = "", curve = "", start;
  for (dose = 0; dose <= MAX_DOSE; dose += 0.5) {
    start = dose === 0 ? "M" : "L";
    line += start + xDose(dose).toFixed(1) + " " + yLogit(logOdds(dose)).toFixed(1);
    curve += start + xDose(dose).toFixed(1) + " " + yProb(plogis(logOdds(dose))).toFixed(1);
  }
  set("bnw-line", { d: line });
  set("bnw-curve", { d: curve });

  // two decimals, without a "-0.00"
  function twoDecimals(number) {
    var text = number.toFixed(2);
    return Number(text) === 0 ? "0.00" : text;
  }

  function update() {
    var doseNow = Number(slider.value);
    var logit = logOdds(doseNow), p = plogis(logit);
    // the two labels of the bars are rounded together, so that they add up to 1
    var shown = p.toFixed(2), rest = (1 - Number(shown)).toFixed(2);
    var x = xDose(doseNow), yL = yLogit(logit), yP = yProb(p);
    document.getElementById("bnw-dose-value").textContent = doseNow + " mg";
    document.getElementById("bnw-logit-title").textContent = "log-odds = " + twoDecimals(logit);
    document.getElementById("bnw-p-title").textContent = "p = " + shown;
    document.getElementById("bnw-p-notation").textContent = shown;
    set("bnw-logit-point", { cx: x, cy: yL });
    set("bnw-logit-drop", { x1: x, x2: x, y1: BOTTOM, y2: yL });
    set("bnw-logit-across", { x1: LEFT, x2: x, y1: yL, y2: yL });
    set("bnw-point", { cx: x, cy: yP });
    set("bnw-drop", { x1: x, x2: x, y1: BOTTOM, y2: yP });
    set("bnw-across", { x1: LEFT, x2: x, y1: yP, y2: yP });
    set("bnw-bar0", { x1: xOutcome(0), x2: xOutcome(0), y1: yProb(0), y2: yProb(1 - p) });
    set("bnw-bar1", { x1: xOutcome(1), x2: xOutcome(1), y1: yProb(0), y2: yP });
    set("bnw-label0", { x: xOutcome(0), y: yProb(1 - p) - 7 }).textContent = rest;
    set("bnw-label1", { x: xOutcome(1), y: yP - 7 }).textContent = shown;
  }
  slider.addEventListener("input", update);
  update();
})();
