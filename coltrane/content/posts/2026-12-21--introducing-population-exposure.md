---
title: Introducing population-exposure
slug: introducing-population-exposure
published_at: '2026-12-21T03:18:29-08:00'
repr_image: https://palewi.re/static/img/introducing-population-exposure.png
---
<img src="/static/img/introducing-population-exposure.png" alt="Screenshot of the population-exposure documentation page, showing a globe of the Americas with bars rising from the map to show how many people live in each half-degree cell, and a chart of the share of global population by heat stress level.">

<p>Today, I'm happy to release <a href="https://palewi.re/docs/population-exposure/"><em>population-exposure</em></a>, an open-source software library that makes it easier to estimate how many people live inside any area on a map.</p>

<p>Hand it a footprint of flood depths, earthquake tremors, heat stress or anything else, and it will use the <a href="https://www.python.org/">Python</a> programming language to combine your data with population maps developed by scientists at <a href="https://www.ornl.gov/">Oak Ridge National Laboratory</a>, <a href="https://www.columbia.edu/">Columbia University</a>, <a href="https://www.nasa.gov/">NASA</a>, the <a href="https://commission.europa.eu/">European Commission</a> and the <a href="https://www.southampton.ac.uk/">University of Southampton</a>.</p>

<p>You can find documentation and examples at <a href="https://palewi.re/docs/population-exposure/">https://palewi.re/docs/population-exposure/</a></p>

<p>This release is an outgrowth of the <a href="https://www.reuters.com/graphics/CLIMATE-AUTOMATED/MONITOR/akpeykqqapr/">Reuters Climate Monitor</a>, our real-time dashboard that aims to track the slow-moving effects of climate change at the speed of news. We use it to report, each day, the number of people living in extreme heat.</p>

<p>My colleague Casey Miller pioneered the population estimation tool earlier this spring, plotting how many people are affected by National Weather Service alerts. After expanding and improving it together throughout the year, we're ready to share it with others.</p>

<p>Last week, I used it in the latest edition of our ongoing series, <a href="https://www.reuters.com/investigates/special-report/climate-heatstorms-usa/">"The Age of Heat Storms,"</a> calculating that nearly 9 in 10 Americans are experiencing fewer heat waves than the global average.</p>

<p>This is one of several open-source releases that have grown out of our climate work this year. An earlier example is <a href="https://palewi.re/docs/isobands/"><em>isobands</em></a>, which can take dense gridded datasets, like weather data, and present them as smoothed-out contours.</p>

<p>My Christmas wish is that these projects help other journalists do similar work and sparks critiques that make the code better. Let me know what you think in the comments.</p>
