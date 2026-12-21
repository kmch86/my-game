extends RefCounted

# Shared by the lobby, wardrobe, game boards and results.
# Timing cues, puzzle pieces and player-selected dyes keep independent colors.
const BACKDROP=Color("170f10")
const BACKGROUND=Color("211617")
const GUTTER=Color("291c1c")
const PANEL=Color("362525")
const BUTTON=Color("50342d")
const BORDER=Color("714838")
const SELECTED=Color("562c1a")
const ACCENT=Color("ffa34f")
const TEXT=Color("fff3df")
const MUTED=Color("dabdab")
const DISABLED=Color("a18375")
const GOLD=Color("ffda72")
const DANGER=Color("ff7781")
const SAFE=Color("60e3a5")
const TILE=Color("3b2926")
const RAISED=Color("56392f")
const CELL=Color("4b342f")
const CELL_EDGE=Color("795544")
const HIGHLIGHT=Color("784125")

const INK=Color("281b22")
const PAPER=Color("fff6dc")
const COVER=[
	"ff8856","83caff","c1a0ff","ffcf54","66d8bb","ff92af","a4db67","ffad56","7cdccf","fda08a",
	"ffbc5b","8ad2fd","76d6ac","fc9998","aba2ff","8ce0dc","fbd36e","a5dd74","f99db3","ff9061",
	"81dbcf","ffa585","b09bff","ff8e83","8cc7ff","ffcb64","ace583","f5a7cf","78ded5","ffaa65",
	"91d6fd","ff996b","83dbc6","c29fff","b4df76","ffcb62","ffa3bb","76ccfc","75dbbe","ff9465"]

static func cover(id):
	return Color(COVER[id]) if id<COVER.size() else ACCENT
