class_name Badges
extends RefCounted

# Hand-pixelled icons in the same order as Upgrades.Item.
const COLORS := {
	"x": Color("2b1628"),
	"w": Color("fff5bf"),
	"y": Color("ffbd36"),
	"o": Color("bd5123"),
	"r": Color("f84939"),
	"b": Color("4cb6c5"),
	"s": Color("96ecf0"),
	"p": Color("86444a")
}
const ICONS := [
	[
		"....xxxxx....",
		"..xxrrrrrxx..",
		".xrwwwwwwwrx.",
		".xrwrrrrrwrx.",
		"xrwrrwwwrrwrx",
		"xrwrwrrrwrwrx",
		"xrwrwryrwrwrx",
		"xrwrwrrrwrwrx",
		"xrwrrwwwrrwrx",
		".xrwrrrrrwrx.",
		".xrwwwwwwwrx.",
		"..xxrrrrrxx..",
		"....xxxxx...."
	],
	[
		".xxxxxxx.....",
		".xyyyyox.....",
		".xorroox.....",
		".xorrrox.....",
		".xorrrox.....",
		".xorroox.....",
		"xxssbbxx.....",
		"xbbbwyoxx....",
		".xyyxorooxxx.",
		"xywyyoorrrox.",
		"..xxoopppppx.",
		"..xxxx..xxxx.",
		"............."
	],
	[
		"......x......",
		"....xxyxx....",
		"..xxoywoyxx..",
		".xoyyoyyoyox.",
		"..xyowoyyoyx.",
		"xxyowoyoyyoxx",
		".xoyyyoywoyx.",
		".xyoyyyowyoxy",
		".xyyoyowoyox.",
		"..xoyyyoyyox.",
		"..xxooyyoxx..",
		"....xxoxx....",
		".......x....."
	],
	[
		".....xxx.....",
		".....xyx.....",
		"....xwyox....",
		"....xwyox....",
		"xxxxwwyyoxxxx",
		"xywwyyyyyyyox",
		".xoyywwwyyox.",
		"..xoyyyyyox..",
		"..xwyyooyox..",
		"..xwyoxxyox..",
		".xwoxx..xyox.",
		".xxx.....xxx.",
		"............."
	],
	[
		"......xxxxxx.",
		".....xwwyyx..",
		"....xwwyyx...",
		"...xwwyyx....",
		"..xwwyyx.....",
		".xwwyyyxxxxx.",
		".xxxxyyyyox..",
		"....xyyyox...",
		"...xyyyox....",
		"...xyyox.....",
		"..xyox.......",
		".xyox........",
		".xx.........."
	],
	[
		"..xxx...xxx..",
		".xyoxx.xxoyx.",
		".xyroxxxoryx.",
		".xyyroxoryyx.",
		"..xyyoxoyox..",
		"..xrooxoorx..",
		".xyyooxoooyx.",
		".xywoyxyowyx.",
		".xyooyxyooox.",
		".xooooxoooox.",
		".xorooxoorox.",
		".xyoox.xooyx.",
		".xxxx...xxxx."
	],
	[
		"....xxxxx....",
		"....xyyox....",
		"...xwssssx...",
		"....xsbx.....",
		"...xwssbx....",
		"..xwssbbbx...",
		"..xwrrwrrbx..",
		"..xwrrwrrbx..",
		"..xrwwwwwrx..",
		"..xrrrwrrrx..",
		"..xrrrwrrrx..",
		"..xoooooox...",
		"...xxxxxx...."
	],
	[
		".............",
		"..x...x...x..",
		".xyx.xyx.xyx.",
		"xwyoxwyoxwyox",
		"xwyoxwyoxwyox",
		"xwyoxwyoxwyox",
		"xxxxxxxxxxxxx",
		"xpooxpooxpoox",
		"xpppxpppxpppx",
		"xxxxxxxxxxxxx",
		"xwyoxwyoxwyox",
		"xxxxxxxxxxxxx",
		"............."
	]
]


static func paint(canvas: CanvasItem, item: int, center: Vector2, size: int) -> void:
	var art: Array = ICONS[item]
	var origin := (center - Vector2.ONE * 6.5 * size).round()
	for y in art.size():
		var row: String = art[y]
		for x in row.length():
			if row[x] != ".":
				canvas.draw_rect(
					Rect2(origin + Vector2(x, y) * size, Vector2.ONE * size), COLORS[row[x]]
				)
