#include <console>
#pragma rational Float

new g_modern: int[];
new g_owned_sl: int[]<owned>;

stock SumModern(items: int[]): int {
	new total: int = 0;
	for (new i = 0; i < items.len(); i++) {
		total += items[i];
	}
	return total;
}

stock MakeModernRange(n: int): int[] {
	new res: int[] = make(int[], 0, n);
	for (new i = 0; i < n; i++) {
		res.push(i * 10);
	}
	return res;
}

stock MakeOwnedSlice(): int[]<owned> {
	new out: int[]<owned> = [5, 10, 15];
	return move(out);
}

stock ReturnLiteralSlice(): int[] {
	return [7, 14, 21];
}

stock ReadBorrowedSlice(s: int[]<borrowed, const>): int {
	return s.first() + s.last();
}

stock AppendBorrowedSlice(s: int[]<borrowed, mut>, val: int) {
	s.push(val);
}

stock TakeOwnedSlice(s: int[]<owned>): int {
	return s.len();
}

main() {
	// 1. Typed slice declaration & array literal initialization
	new nums: int[] = [10, 20, 30];
	assert(nums.len() == 3);
	assert(!nums.isEmpty());
	assert(nums.first() == 10);
	assert(nums.last() == 30);

	// 2. Method-style push (single, variadic, chained), pop, clear
	nums.push(40);
	nums.push(50, 60);
	assert(nums.len() == 6);
	assert(nums.last() == 60);

	new popped: int = nums.pop();
	assert(popped == 60);
	assert(nums.len() == 5);
	assert(nums.last() == 50);

	// 3. Push onto empty literal [] and nil slice
	new empty_sl: int[] = [];
	assert(empty_sl.isEmpty());
	assert(empty_sl.len() == 0);
	empty_sl.push(1).push(2).push(3);
	assert(empty_sl.len() == 3);
	assert(empty_sl[0] == 1 && empty_sl[1] == 2 && empty_sl[2] == 3);

	new nil_sl: int[];
	assert(nil_sl.isEmpty());
	nil_sl.push(99);
	assert(nil_sl.len() == 1 && nil_sl.first() == 99);

	// 4. reserve, shrink, clear
	nil_sl.reserve(32);
	assert(nil_sl.cap() == 32 && nil_sl.len() == 1);
	nil_sl.shrink();
	assert(nil_sl.cap() == 1 && nil_sl.len() == 1);
	nil_sl.clear();
	assert(nil_sl.isEmpty() && nil_sl.len() == 0 && nil_sl.cap() == 1);

	// 5. Typed float[] and bool[] slices + space before colon
	new prices: float[] = [1.5, 2.5, 3.5];
	assert(prices.len() == 3);
	prices.push(4.5);
	assert(_:prices.last() == _:4.5);
	new p_pop: float = prices.pop();
	assert(_:p_pop == _:4.5);

	new flags : bool[] = [true, false];
	flags.push(true);
	assert(flags.len() == 3 && flags.first() == true && flags.last() == true);

	// 6. make(T[], len[, cap]) and slice(...) constructor with type inference
	new m1 = make(int[], 3, 10);
	assert(m1.len() == 3 && m1.cap() == 10);
	m1[0] = 11;
	m1[1] = 22;
	m1[2] = 33;

	new inferred = slice(100, 200, 300);
	assert(inferred.len() == 3 && inferred.first() == 100 && inferred.last() == 300);
	inferred.push(400);
	assert(inferred.len() == 4 && inferred[3] == 400);

	new empty_ctor = slice();
	assert(empty_ctor.isEmpty());
	empty_ctor.push(7);
	assert(empty_ctor.len() == 1 && empty_ctor[0] == 7);

	// 7. copyFrom (including literal slice argument)
	new dst: int[] = make(int[], 3);
	new copied: int = dst.copyFrom([4, 5, 6]);
	assert(copied == 3 && dst[0] == 4 && dst[1] == 5 && dst[2] == 6);

	// 8. Functions: parameters, literal argument, return types
	assert(SumModern(nums) == 10 + 20 + 30 + 40 + 50);
	assert(SumModern([1, 2, 3, 4]) == 10);

	new rng: int[] = MakeModernRange(5);
	assert(rng.len() == 5 && SumModern(rng) == 100);

	new lit_ret: int[] = ReturnLiteralSlice();
	assert(lit_ret.len() == 3 && lit_ret[0] == 7 && lit_ret[2] == 21);

	// 9. Global modern slice & assignment of literal [] / [...]
	g_modern = [8, 9];
	g_modern.push(10);
	assert(g_modern.len() == 3 && g_modern.last() == 10);
	g_modern = [];
	assert(g_modern.isEmpty());

	// 10. Ownership + modern slice syntax + .clone()
	{
		new owned_a: int[]<owned> = MakeOwnedSlice();
		assert(ReadBorrowedSlice(owned_a) == 20);
		AppendBorrowedSlice(&mut owned_a, 25);
		assert(owned_a.len() == 4 && owned_a.last() == 25);

		new cloned_b: int[]<owned> = owned_a.clone();
		cloned_b.push(999);
		assert(owned_a.len() == 4);
		assert(cloned_b.len() == 5 && cloned_b.last() == 999);

		assert(TakeOwnedSlice(move(cloned_b)) == 5);
		assert(TakeOwnedSlice(owned_a.clone()) == 4);
	}

	// Global owned modern slice
	g_owned_sl = [42, 43];
	assert(g_owned_sl.len() == 2 && g_owned_sl[0] == 42);
	delete g_owned_sl;

	// 11. JSON array literals MUST remain unaffected
	new j: json<owned> = [1, 2, 3];
	new jlen: int = len(j);
	assert(jlen == 3);

	// 12. Classic/legacy Go-style syntax interoperability
	new []legacy = []{10, 20};
	legacy = append(legacy, 30);
	legacy.push(40);
	assert(len(legacy) == 4 && legacy.len() == 4 && legacy.last() == 40);

	print("SliceModern OK\n");
}
