set terminal pngcairo size 900,500 enhanced font 'sans,11'
set output 'out/chart.png'
set datafile separator ','
set xdata time
set timefmt '%Y-%m-%dT%H:%M:%SZ'
set format x '%H:%M'
set grid
set key outside bottom horizontal
set title 'Your sky: temperature and air pressure'
set ylabel 'Temperature (C)'
set y2label 'Pressure (hPa)'
set ytics nomirror
set y2tics
plot 'out/work/world.csv' using 1:3 with lines lw 2 title 'Temperature' axes x1y1, '' using 1:4 with lines lw 2 title 'Pressure' axes x1y2
