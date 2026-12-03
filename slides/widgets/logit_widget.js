// plogis() and qlogis() in the browser. Each slider is the argument of one
// function: log-odds for plogis(), a probability for qlogis(). The result is
// printed as R prints it: 7 significant digits, no trailing zeros.
(function () {
  "use strict";
  function plogis(x) { return 1 / (1 + Math.exp(-x)); }
  function qlogis(p) { return Math.log(p / (1 - p)); }
  function rPrint(value) { return String(Number(value.toPrecision(7))); }
  function show(id, fun, argument, value) {
    document.getElementById(id + "-call").innerHTML =
      '<span class="lgw-fu">' + fun + '</span>(<span class="lgw-num">' + argument + "</span>)";
    document.getElementById(id + "-out").textContent = "[1] " + rPrint(value);
  }
  var sliderX = document.getElementById("lgw-x"), sliderP = document.getElementById("lgw-p");
  function update() {
    // the slider gives text: back to a number with the decimals of its step
    var x = Number(Number(sliderX.value).toFixed(1)), p = Number(Number(sliderP.value).toFixed(2));
    show("lgw-x", "plogis", String(x), plogis(x));
    show("lgw-p", "qlogis", String(p), qlogis(p));
  }
  sliderX.addEventListener("input", update);
  sliderP.addEventListener("input", update);
  update();
})();
