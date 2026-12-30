extends RefCounted
## UV swatches from the project's approved costume and prop artwork.
## Face rectangles are centred at eye level on the frontal plates.
const SIZE=1024
const CUTS={
	"hero":[19,332,47,65,93],
	"qing":[21,187,76,65,97],
	"master":[21,795,31,65,98],
	"inn":[21,495,86,65,94],
	"patient":[21,1162,27,78,104],
	"witness":[21,1503,85,68,99],
	"porter":[22,607,66,66,96],
	"river":[22,865,77,62,89],
	"healer":[22,385,112,58,93],
	"trader":[22,139,91,66,95],
	"vendor":[22,1569,107,62,98],
	"runner":[22,1124,84,65,92],
	"escort":[23,169,50,66,96],
	"guild":[23,477,81,68,97],
	"straw":[23,793,69,66,97],
	"masked":[23,1128,77,66,96],
	"captain":[23,1432,42,71,101],
	"marshal":[24,119,157,56,76],
	"jailer":[24,385,144,68,102],
	"guard":[24,673,124,66,87],
	"soldier":[24,973,154,59,86],
	"arrow":[24,1268,153,57,78],
	"flag":[24,1521,150,61,91],
	"red":[20,200,482,196,69],
	"weave":[20,150,670,108,182],
	"hair":[20,294,104,59,79],
	"skin":[20,338,297,36,58],
	"arm":[20,698,163,48,76],
	"belt":[20,632,361,142,54],
	"shoe":[20,690,842,77,37],
	"bind":[20,680,629,49,150],
	"robe":[19,1261,480,90,138],
	"trim":[21,185,480,26,130],
	"satin":[23,900,660,29,76],
	"linen":[21,1497,465,51,150],
	"hide":[23,119,258,91,63],
	"strawhat":[23,766,72,98,18],
	"metal":[24,676,252,80,87],
	"link":[24,1509,304,53,76],
	"gilt":[25,1141,765,91,62],
	"blade":[25,466,126,688,25],
	"scabbard":[25,660,349,467,33],
	"wrap":[25,133,129,152,25],
	"bag":[19,272,396,21,30]
}
static func positions():
	var x=0
	var y=0
	var tallest=0
	var regions={}
	for key in CUTS:
		var a=CUTS[key]
		if x+a[3]+16>SIZE:
			y+=tallest
			x=0
			tallest=0
		regions[key]=Rect2(x+8,y+8,a[3],a[4])
		x+=a[3]+16
		tallest=maxi(tallest,a[4]+16)
	assert(y+tallest<=SIZE)
	return regions
