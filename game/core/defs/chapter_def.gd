class_name ChapterDef
extends GameDef
## Story chapter. The id is the chapter number as text: "1", "2", ...

var recommended_level: int = 1
var location: StringName
var flags: Dictionary = {}           ## flags set when dev mode jumps here
