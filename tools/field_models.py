"""Run from the project root after tools/sculpt.py. Uses the same meshing functions."""
from pathlib import Path
exec(Path('tools/sculpt.py').read_text().split('canvas(((-14,-20')[0])
# Heavy canvas hood with a rolled face opening.
canvas(((-24,-33,-22),(24,24,26)),.39)
form(0,1,4,14.8,18.,15.2,p=2.56)
form(0,-12,6,15.9,14,13.6,4.)
sym(12,-10,0,5.,18,12.,2.,9)
form(0,-21,4,20.,8.,17.,3)
form(0,6,-5.4,14.4,11.5,10.,2.)
form(0,-3,-10.7,12.3,15,15,1.4,p=2.5,cut=True)
out('cowl',6100,.052,.29)
# Wrapped shemagh with transverse folds.
canvas(((-26,-13,-26),(26,14,25)),.44)
for i in range(5):
 form(0,-6+2.95*i,0,20-i*.92,3.7,20.-.9*i,1.2,r=6*sin(i),tilt=-7+4*i)
form(0,0,0,10,18,12,cut=True)
out('scarf',3350,.092,.197)
# Curved segmented pauldrons with flared bottom edges.
canvas(((-17,-26,-17),(17,14,17)),.39)
for i in range(3):
 form(0,-2-i*5.7,0,11.35-i*.65,9.3-i*.73,11.94-i*.72,1.,p=2.7)
d=np.maximum(d,-Y-15.-3.*np.cos(Z*.19))
form(0,-8,0,8.6,14,9.8,cut=True)
out('pauldron',2300,.025)
canvas(((-24,-24,-14),(24,27,18)),.47)
form(0,0,0,17.,20.,9.,p=3.6)
form(0,9,7,14.8,9.7,5.8,1.,p=3.6)
form(0,-10,8,14.8,7.7,6.5,1.,p=3.7)
sym(16,-2,2,5.,14.,6.6,1.,p=3.7)
out('ruck',4350,.06,.12)
# Four species share a base skull. Shape layers grow from real joints.
canvas(((-31,-12,-27),(31,45,33)),.59)
for i in range(24):
 angle=i*2.39996
 x,z=sin(angle),cos(angle)
 form(16*x,9+9*(i%3),12*z,9+2*cos(i),8+3*sin(i),8,2,r=19*x,p=2.7)
form(0,14,0,17.,35.,12.,1.,cut=True)
out('crust',5300,.26)
canvas(((-12,-5,-18),(12,37,16)),.42)
for i in range(12):
 form(0,2.+2.5*i,-.08*i*i,6.3-.45*i,5-.2*i,6.-.41*i,1.6)
out('hook',1320,.09)
canvas(((-12,-19,-16),(12,20,14)),.32)
form(0,0,1,9.,12.,9.,p=2.56)
sym(4,1,-5,5.6,7.3,6.,2.,-15)
for i in range(5):sym(6,7-2.8*i,-4,4.3,1.4,7,.56,15)
out('sac',2040,.097)
canvas(((-13,-19,-18),(13,27,20)),.36)
for i in range(22):
 x=sin(i*2.4)
 z=cos(i*2.4)
 form(x*7,(i%4)*3+2,z*8+2,3.+sin(i),6.+cos(i),5.,1.33,r=x*17,tilt=z*15)
form(0,0,-7,10.,11.,11.,cut=True)
out('mange',3300,.26,.29)
# Wreck body, arches, sheared bonnet. Local X runs along wheelbase.
canvas(((-270,-20,-114),(270,187,114)),2.)
form(0,67,0,231,43,93,p=4.7)
form(-18,96,0,157,49,83,12,p=3.5)
form(0,118,0,139,41,99,4,p=3.5,cut=True)
form(1,132,0,190,46,76,5,p=3.,cut=True)
sym(144,38,0,43,44,122,cut=True)
d+=np.sin(Y*.25+X*.19)*np.clip((X-100)/60,0.,1.)*2.
out('wreck',5280,.16)
