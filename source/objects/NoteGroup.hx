package objects;

import haxe.ds.ArraySort;
import objects.Note.CastNote;

class NoteGroup extends FlxTypedGroup<Note>
{
    var pool:Array<Note> = [];
    var _ecyc_e:Note;
    var living:Int = 0;
    var tracksLiving:Bool = false;
    public var sortDirty(default, null):Bool = true;
    
    // for sorting
    var sortArr:Array<Note> = [];
    var indexArr:Array<Int> = [];
    var range:Int = 0;

    public function push(n:Note) {
        if (tracksLiving) living -= Std.int(n.density) ?? 1;
        pool.push(n);
    }

    public function spawnNote(castNote:CastNote) {
        if (pool.length > 0) {
            _ecyc_e = pool.pop();
            _ecyc_e.exists = true;
        } else {
            _ecyc_e = new Note();
            members.push(_ecyc_e);
            ++length;
        }
        _ecyc_e.recycleNote(castNote);
        living += Std.int(_ecyc_e.density) ?? 1;
        tracksLiving = true;
        sortDirty = true;
        return _ecyc_e;
    }

    public function markSorted() {
        sortDirty = false;
    }

    public function markDirty() {
        sortDirty = true;
    }

    override public function clear():Void {
        super.clear();
        pool.resize(0);
        living = 0;
        tracksLiving = false;
        sortDirty = true;
    }

    override function update(elapsed:Float) {
		if (PlayState.inPlayState && PlayState.instance.cpuControlled) return;
        super.update(elapsed);
    }

    public function fasterSort(reverse:Bool = false) {
        // sortArr = members.filter(note -> note.visible);
        range = 0;
        for (i => note in members) {
            if (note.visible) {
                sortArr[range] = note;
                indexArr[range++] = i;
            }
        }

        if (sortArr.length > range) {
            sortArr.resize(range);
            indexArr.resize(range);
        }
        
        ArraySort.sort(sortArr, (a,b) -> reverse ? noteSort(b, a) : noteSort(a, b));
        indexArr.sort((a,b) -> a - b);

        for (index => i in indexArr) members[i] = sortArr[index];
    }

    public static function noteSort(a:Note, b:Note):Int {
        return if (a.strumTime != b.strumTime) {
            a.strumTime > b.strumTime ? -1 : 1;
        } else if (a.isSustainNote != b.isSustainNote) {
            a.isSustainNote ? -1 : 1;
        } else 0;
    }

    public function debugInfo():Array<Float> {
        living = countLiving();
        return [living, length, living * 100.0 / Math.max(length, 1), length];
    }

	var count:Int = 0;
    override public function countLiving():Int
	{
        if (tracksLiving) return living;

        count = 0;
		for (basic in members)
		{
			if (basic != null && basic.exists && basic.alive) count += Std.int(basic.density) ?? 1;
		}

		return count;
	}
}