// From the dose to the count of a patient, in three panels.
// Left: the straight line of the model gives the logarithm of the mean for the
// dose of the slider. Centre: exp() turns it into the mean, lambda. Right: the
// count of that patient comes out of a Poisson with that mean.
// The two coefficients of the line come from R, in data-b0 and data-b1 of the div.
(function () {
  "use strict";
  var NS = "http://www.w3.org/2000/svg";
  var root = document.getElementById("poisson-widget");
  var b0 = Number(root.getAttribute("data-b0")), b1 = Number(root.getAttribute("data-b1"));
  var slider = document.getElementById("psw-dose");
  var MAX_DOSE = 40, MAX_COUNT = 14, TOP_PROB = 0.45;

  // the plot area, the same in the three panels (SVG units)
  var LEFT = 50, RIGHT = 244, BOTTOM = 200, TOP = 30, TICK = 4;
  function logMean(dose) { return b0 + b1 * dose; }
  // the probability of a count k in a Poisson with mean lambda
  function dpois(k, lambda) {
    var logFactorial = 0, i;
    for (i = 2; i <= k; i += 1) { logFactorial += Math.log(i); }
    return Math.exp(k * Math.log(lambda) - lambda - logFactorial);
  }

  // the range of the logarithm between 0 and 40 mg, with some air at both ends
  var lowest = Math.min(logMean(0), logMean(MAX_DOSE));
  var highest = Math.max(logMean(0), logMean(MAX_DOSE));
  var air = 0.08 * (highest - lowest);
  // the top of the scale of the mean: the first even number above the largest mean
  var topMean = 2 * Math.ceil(Math.exp(highest) / 2);
  lowest -= air;
  highest += air;

  // the scales
  function xDose(dose) { return LEFT + (dose + 2) / (MAX_DOSE + 4) * (RIGHT - LEFT); }
  function yLog(value) { return BOTTOM - (value - lowest) / (highest - lowest) * (BOTTOM - TOP); }
  function yMean(mean) { return BOTTOM - (mean + 0.04 * topMean) / (1.08 * topMean) * (BOTTOM - TOP); }
  function yProb(p) { return BOTTOM - p / TOP_PROB * (BOTTOM - TOP); }
  function xCount(count) { return LEFT + (count + 1) / (MAX_COUNT + 2) * (RIGHT - LEFT); }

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
  var ticksLog = document.getElementById("psw-ticks-log");
  var ticksMean = document.getElementById("psw-ticks-mean");
  var ticksCount = document.getElementById("psw-ticks-count");
  var value, dose, count;
  // the logarithm: one tick every 0.5
  for (value = Math.ceil(lowest * 2) / 2; value <= highest; value += 0.5) {
    yTick(ticksLog, yLog(value), value.toFixed(1));
  }
  // the mean: one tick every 2 episodes
  for (value = 0; value <= topMean; value += 2) {
    yTick(ticksMean, yMean(value), String(value));
  }
  [0, 0.2, 0.4].forEach(function (p) { yTick(ticksCount, yProb(p), p.toFixed(1)); });
  for (dose = 0; dose <= MAX_DOSE; dose += 10) {
    xTick(ticksLog, xDose(dose), String(dose));
    xTick(ticksMean, xDose(dose), String(dose));
  }
  [0, 5, 10].forEach(function (k) { xTick(ticksCount, xCount(k), String(k)); });

  // the straight line (logarithm) and the curve (mean) from 0 to 40 mg
  var line = "", curve = "", start;
  for (dose = 0; dose <= MAX_DOSE; dose += 0.5) {
    start = dose === 0 ? "M" : "L";
    line += start + xDose(dose).toFixed(1) + " " + yLog(logMean(dose)).toFixed(1);
    curve += start + xDose(dose).toFixed(1) + " " + yMean(Math.exp(logMean(dose))).toFixed(1);
  }
  set("psw-line", { d: line });
  set("psw-curve", { d: curve });

  // one bar per count, from 0 to MAX_COUNT. Their height changes with the slider
  var barsGroup = document.getElementById("psw-bars"), bars = [];
  for (count = 0; count <= MAX_COUNT; count += 1) {
    bars.push(barsGroup.appendChild(svg("line", {
      "class": "psw-bar", x1: xCount(count), x2: xCount(count), y1: yProb(0), y2: yProb(0)
    })));
  }

  // two decimals, without a "-0.00"
  function twoDecimals(number) {
    var text = number.toFixed(2);
    return Number(text) === 0 ? "0.00" : text;
  }

  function update() {
    var doseNow = Number(slider.value);
    var logNow = logMean(doseNow), mean = Math.exp(logNow);
    var x = xDose(doseNow), yL = yLog(logNow), yM = yMean(mean);
    document.getElementById("psw-dose-value").textContent = doseNow + " mg";
    document.getElementById("psw-log-title").textContent = "log(λ) = " + twoDecimals(logNow);
    document.getElementById("psw-mean-title").textContent = "λ = " + mean.toFixed(2);
    document.getElementById("psw-mean-notation").textContent = mean.toFixed(2);
    set("psw-log-point", { cx: x, cy: yL });
    set("psw-log-drop", { x1: x, x2: x, y1: BOTTOM, y2: yL });
    set("psw-log-across", { x1: LEFT, x2: x, y1: yL, y2: yL });
    set("psw-point", { cx: x, cy: yM });
    set("psw-drop", { x1: x, x2: x, y1: BOTTOM, y2: yM });
    set("psw-across", { x1: LEFT, x2: x, y1: yM, y2: yM });
    bars.forEach(function (bar, k) { bar.setAttribute("y2", yProb(dpois(k, mean))); });
    // the mean of the distribution: a dashed line at lambda, with its label on top
    set("psw-mean-line", { x1: xCount(mean), x2: xCount(mean), y1: BOTTOM, y2: TOP + 14 });
    set("psw-mean-label", { x: xCount(mean), y: TOP + 9 });
  }
  slider.addEventListener("input", update);
  update();
})();
