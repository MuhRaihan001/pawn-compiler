class Item {
	x: int = 1;
}

main() {
	// 1. clone() after move on primitive owned -> error 300
	new a: int<owned> = 10;
	new b: int<owned> = move(a);
	new c: int<owned> = clone(a);

	// 2. clone() after delete on class owned -> error 300
	new it: Item<owned> = new Item();
	delete it;
	new it2: Item<owned> = clone(it);

	// 3. clone() while mutably borrowed -> error 321
	new n: int<owned> = 5;
	new nm: int<borrowed, mut> = &mut n;
	new n2: int<owned> = clone(n);

	// 4. clone() on uninitialized owned -> error 325
	new u: int<owned>;
	new u2: int<owned> = clone(u);

	// 5. Borrow temporary returned by clone() -> error 311
	new bad_ref: int<borrowed> = clone(b);

	// 6. clone() on multi-dimensional fixed array -> error 314
	new mat[2][2] = { {1, 2}, {3, 4} };
	new bad_mat = clone(mat);

	#pragma unused c, it2, nm, n2, u2, bad_ref, bad_mat
}
