#include <console>
#pragma rational Float

new g_profile_dtor: int = 0;
new g_derived_dtor: int = 0;
new g_shape_dtor: int = 0;

class Address {
	city: string;
	zip: int = 0;

	constructor(city: string, zip: int) {
		this.city = city;
		this.zip = zip;
	}
}

class Profile {
	name: string;
	meta: json;
	addr: Address;

	constructor(name: string, meta: json, addr: Address) {
		this.name = name;
		this.meta = meta;
		this.addr = addr;
	}

	destructor() {
		g_profile_dtor++;
	}
}

class Node {
	val: int = 0;
	next: Node;

	constructor(v: int) {
		this.val = v;
	}
}

class BaseDoc {
	id: int = 0;
	label: string;

	constructor(id: int, label: string) {
		this.id = id;
		this.label = label;
	}

	virtual Score(): int {
		return this.id;
	}

	virtual Bump(delta: int) {
		this.id += delta;
	}

	virtual destructor() {
	}
}

class RichDoc extends BaseDoc {
	extra: int = 0;
	cfg: json;

	constructor(id: int, label: string, extra: int, cfg: json) {
		super(id, label);
		this.extra = extra;
		this.cfg = cfg;
	}

	override Score(): int {
		new v: int = this.cfg.v;
		return this.id + this.extra + v;
	}

	override Bump(delta: int) {
		this.extra += delta;
		new cur: int = this.cfg.v;
		this.cfg.v = cur + delta;
	}

	override destructor() {
		g_derived_dtor++;
	}
}

interface IShape {
	Area(): int;
	Scale(k: int);
}

class Rect implements IShape {
	w: int = 0;
	h: int = 0;
	tag: json;

	constructor(w: int, h: int) {
		this.w = w;
		this.h = h;
		this.tag = { kind: "rect", scale: 1 };
	}

	Area(): int {
		new s: int = this.tag.scale;
		return this.w * this.h * s;
	}

	Scale(k: int) {
		this.w *= k;
		this.h *= k;
		this.tag.scale = k;
	}

	destructor() {
		g_shape_dtor++;
	}
}

class Circle implements IShape {
	r: int = 0;
	title: string;

	constructor(r: int, title: string) {
		this.r = r;
		this.title = title;
	}

	Area(): int {
		return 3 * this.r * this.r;
	}

	Scale(k: int) {
		this.r *= k;
	}

	destructor() {
		g_shape_dtor++;
	}
}

stock ConsumeOwnedInt(v: int<owned>): int {
	return v + 1;
}

stock CloneShape(s: IShape<borrowed, const>): IShape<owned> {
	return clone(s);
}

stock CloneBase(d: BaseDoc<borrowed, const>): BaseDoc<owned> {
	return clone(d);
}

main() {
	// 1. Primitives / value types with ownership (including negative values with 0x80000000 bit)
	{
		new i1: int<owned> = -2146435072;
		new ir: int<borrowed, const> = i1;
		new i2: int<owned> = clone(i1);
		new i3: int<owned> = clone(ir);
		assert(i1 == -2146435072);
		assert(i2 == -2146435072);
		assert(i3 == -2146435072);
		assert(ConsumeOwnedInt(clone(i2)) == -2146435071);

		new f1: float<owned> = -3.5;
		new f2: float<owned> = clone(f1);
		assert(_:f1 == _:-3.5);
		assert(_:f2 == _:-3.5);

		new b1: bool<owned> = true;
		new b2: bool<owned> = clone(b1);
		assert(b1 == true && b2 == true);

		new a1: any<owned> = -2146435072;
		new a2: any<owned> = clone(a1);
		assert(a1 == -2146435072 && a2 == -2146435072);
		delete a2;

		// Plain scalars, tagged scalars, literals, expressions
		new plain_x = 123;
		new plain_y = clone(plain_x);
		assert(plain_y == 123);

		new Float:tf1 = 2.25;
		new Float:tf2 = clone(tf1);
		assert(_:tf2 == _:2.25);

		new Score:sc1 = Score:88;
		new Score:sc2 = clone(sc1);
		assert(sc2 == Score:88);

		new expr_c: int<owned> = clone(10 + 32);
		assert(expr_c == 42);
	}

	// 2. Strings, string literals, and classic C-string arrays
	{
		new s1: string<owned> = "Hello";
		new sr: string<borrowed, const> = s1;
		new s2: string<owned> = clone(s1);
		new s3: string<owned> = clone(sr);
		assert(s1 == "Hello");
		assert(s2 == "Hello");
		assert(s3 == "Hello");

		new sl_lit: string<owned> = clone("FromLiteral");
		assert(sl_lit == "FromLiteral");

		new cbuf[16] = "ClassicC";
		new sl_cstr: string<owned> = clone(cbuf);
		assert(sl_cstr == "ClassicC");
	}

	// 3. JSON (owned, borrowed, nested element)
	{
		new j1: json<owned> = { user: "Nadia", nested: { score: 10, arr: [1, 2] } };
		new jr: json<borrowed, const> = j1;
		new j2: json<owned> = clone(jr);
		j2.nested.score = 77;
		new s_orig: int = j1.nested.score;
		new s_copy: int = j2.nested.score;
		assert(s_orig == 10 && s_copy == 77);

		new sub: json<owned> = clone(j1.nested);
		sub.score = 55;
		s_orig = j1.nested.score;
		new s_sub: int = sub.score;
		assert(s_orig == 10 && s_sub == 55);
	}

	// 4. Slices (owned, borrowed, tagged, sub-slice)
	{
		new []sl1<owned> = make([]int, 3);
		sl1[0] = 10;
		sl1[1] = 20;
		sl1[2] = 30;
		new []slr<borrowed, const> = sl1;
		new []sl2<owned> = clone(sl1);
		new []sl3<owned> = clone(slr);
		sl2[0] = 999;
		sl3[2] = 888;
		assert(sl1[0] == 10 && sl1[2] == 30);
		assert(sl2[0] == 999 && sl2[2] == 30);
		assert(sl3[0] == 10 && sl3[2] == 888);

		new []sub<owned> = clone(sl1[1:3]);
		assert(len(sub) == 2 && sub[0] == 20 && sub[1] == 30);
		sub[0] = 555;
		assert(sl1[1] == 20);

		new Float:[]fsl1<owned> = Float:[]{1.5, 2.5};
		new Float:[]fsl2<owned> = clone(fsl1);
		fsl2[0] = 9.5;
		assert(_:fsl1[0] == _:1.5 && _:fsl2[0] == _:9.5);
	}

	// 5. Class deep clone (string, json, nested class fields, cyclic guard, null handle)
	{
		g_profile_dtor = 0;
		{
			new p1: Profile<owned> = new Profile("Alice", { level: 5 }, new Address("Jakarta", 10110));
			new p2: Profile<owned> = clone(p1);
			p2.meta.level = 99;
			p2.addr.zip = 40111;
			p2.addr.city = "Bandung";

			new l1: int = p1.meta.level;
			new l2: int = p2.meta.level;
			assert(l1 == 5 && l2 == 99);
			assert(p1.addr.zip == 10110 && p2.addr.zip == 40111);
			assert(p1.addr.city == "Jakarta");
			assert(p2.addr.city == "Bandung");
			assert(p1.name == "Alice");
			assert(p2.name == "Alice");
		}
		assert(g_profile_dtor == 2);

		// Cyclic class graph must not hang or crash
		new n1: Node<owned> = new Node(1);
		new n2: Node<owned> = new Node(2);
		n1.next = n2;
		n2.next = n1;
		new n1_copy: Node<owned> = clone(n1);
		assert(n1_copy.val == 1);
		assert(n1_copy.next.val == 2);

		// Default zero (nil) class handle
		new nil_addr: Address;
		new nil_copy: Address = clone(nil_addr);
		assert(nil_copy == nil);
	}

	// 6. Polymorphic Base<owned> holding Derived instance
	{
		g_derived_dtor = 0;
		{
			new d1: BaseDoc<owned> = new RichDoc(10, "doc", 100, { v: 7 });
			new d2: BaseDoc<owned> = CloneBase(d1);
			assert(d1.Score() == 117);
			assert(d2.Score() == 117);

			d2.Bump(5);
			assert(d1.Score() == 117);
			assert(d2.Score() == 127);
		}
		assert(g_derived_dtor == 2);
	}

	// 7. Interface<owned> cloning (Rect & Circle through IShape)
	{
		g_shape_dtor = 0;
		{
			new sh1: IShape<owned> = new Rect(3, 4);
			new sh2: IShape<owned> = CloneShape(sh1);
			assert(sh1.Area() == 12);
			assert(sh2.Area() == 12);
			sh2.Scale(2);
			assert(sh1.Area() == 12);
			assert(sh2.Area() == 96); // (6 * 8) * scale(2)

			new sh3: IShape<owned> = new Circle(5, "C1");
			new sh4: IShape<owned> = clone(sh3);
			assert(sh3.Area() == 75);
			assert(sh4.Area() == 75);
			sh4.Scale(2);
			assert(sh3.Area() == 75);
			assert(sh4.Area() == 300);
		}
		assert(g_shape_dtor == 4);
	}

	print("OwnershipCloneAll OK\n");
}
