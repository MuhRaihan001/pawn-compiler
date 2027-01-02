# Pawn yang Sudah Dimodifikasi: Referensi Bahasa

Dokumen ini menjelaskan fitur tambahan pada compiler Pawn di repository ini. Isinya disusun berdasarkan source code, dokumentasi, dan file test pada snapshot yang diperiksa.

## Cara membaca dokumen ini

- Baru mengenal Pawn? Baca [Dasar-dasar](#dasar-dasar) dan [Mulai cepat](#mulai-cepat) terlebih dahulu.
- Sudah terbiasa dengan Pawn? Langsung buka fitur yang dicari lewat daftar isi.
- Sebagian besar fitur disajikan dengan urutan yang sama: fungsinya, cara menulisnya, contoh, lalu aturan atau batasan.

Contoh kode memakai kasus umum seperti inventaris, transaksi, dan konfigurasi. `assert(...)` dipakai untuk menunjukkan hasil yang diharapkan: program berhenti dengan error jika kondisinya salah.

## Daftar isi

- [Dasar-dasar](#dasar-dasar)
- [Mulai cepat](#mulai-cepat)
- [1. Strict Type System](#1-strict-type-system)
- [2. Class dan OOP](#2-class-dan-oop)
- [3. Operator titik](#3-operator-titik)
- [4. JSON](#4-json)
- [5. Namespace](#5-namespace)
- [6. Dynamic Slice](#6-dynamic-slice)
- [7. Ownership dan Borrowing](#7-ownership-dan-borrowing)
- [8. Inline function bersarang](#8-inline-function-bersarang)
- [9. Diagnostik compiler](#9-diagnostik-compiler)
- [10. Compiler cache](#10-compiler-cache)
- [11. Baca dan tulis file](#11-baca-dan-tulis-file)
- [12. Async, Await, dan Task](#12-async-await-dan-task)
- [13. Target runtime (-V)](#13-target-runtime--v)
- [14. Optimasi dan laporan ukuran](#14-optimasi-dan-laporan-ukuran)
- [Kompatibilitas dengan Pawn Klasik](#kompatibilitas-dengan-pawn-klasik)
- [Perbandingan dengan library](#perbandingan-dengan-library)
- [Lampiran: hasil benchmark](#lampiran-hasil-benchmark)
- [Sumber rujukan](#sumber-rujukan)

## Dasar-dasar

### Apa itu Pawn

Pawn adalah bahasa skrip dengan sintaks mirip C yang ditanamkan ke dalam aplikasi lain. Compiler mengubah source code menjadi P-Code (bytecode), lalu P-Code dijalankan oleh Abstract Machine (AMX).

### Istilah yang dipakai

| Istilah | Arti |
| --- | --- |
| Pawn Klasik | Pawn tanpa fitur tambahan dari repository ini |
| Cell | Satuan data dasar Pawn |
| AMX | Mesin virtual yang menjalankan hasil kompilasi (file `.amx`) |
| Host | Aplikasi yang menjalankan script, misalnya server game |
| Native function | Fungsi yang disediakan host atau plugin, dideklarasikan dengan kata kunci `native` |
| Heap | Area memori untuk data yang ukurannya ditentukan saat program berjalan |
| Coroutine | Fungsi yang bisa dijeda lalu dilanjutkan dari titik terakhir |

Dalam dokumen ini, "fitur bawaan" berarti fitur yang disediakan compiler atau runtime. Ini berbeda dari kata kunci `native`:

```pawn
native SomeFunction(...);
```

Fitur bawaan tidak menggantikan API milik host. Akses database, jaringan, dan API aplikasi tetap disediakan oleh native function.

### Pawn Klasik secara singkat

```pawn
new quantity = 5;
new Float:price = 125.0;
new numbers[3] = {10, 20, 30};

stock Float:CalculateSubtotal(Float:unitPrice, amount) {
    return unitPrice * amount;
}

main() {
    new Float:subtotal = CalculateSubtotal(price, quantity);

    if (quantity > 0) {
        subtotal = subtotal + numbers[0];
    }
}
```

Pada contoh ini, `new` mendeklarasikan variabel dan `Float:` adalah tag untuk nilai pecahan. Tag membantu compiler memeriksa pemakaian nilai, tetapi bukan sistem tipe yang ketat.

Batasan Pawn Klasik yang melatarbelakangi fitur tambahan:

- Data disimpan dalam cell. Struktur data umumnya dibuat dengan array, tag, dan enum.
- Tidak ada `class` atau `struct`.
- String berupa array karakter.
- Tidak ada pointer umum atau alokasi memori dinamis bebas.
- Akses file, jaringan, atau database bergantung pada host atau library.

## Mulai cepat

Contoh berikut memakai class, tipe eksplisit, dan `assert`.

```pawn
class Product {
    name: string;
    stock: int = 0;

    constructor(name: string, stock: int) {
        this.name = name;
        this.stock = stock;
    }

    AddStock(amount: int) {
        this.stock += amount;
    }

    GetStock(): int {
        return this.stock;
    }
}

main() {
    new item: Product = new Product("Keyboard", 12);
    item.AddStock(5);

    assert(item.GetStock() == 17);
}
```

Untuk mengompilasi dan menjalankan script:

```bash
pawncc script.pwn
amxrun script.amx
```

## 1. Strict Type System

Anda dapat menuliskan tipe data pada variabel, parameter, nilai kembalian, dan field class. Compiler menolak nilai yang tipenya tidak sesuai.

**Sintaks:** `nama: tipe`. Tipe kembalian ditulis setelah daftar parameter.

| Tipe | Isi |
| --- | --- |
| `int` | Bilangan bulat |
| `float` | Bilangan pecahan |
| `bool` | `true` atau `false` |
| `string` | String dinamis |
| `json` | Nilai JSON |
| `Task` | Hasil operasi asinkron |
| `any` | Nilai bebas, dipakai saat butuh fleksibilitas |
| Nama class | Instance dari class tersebut |

```pawn
stock CalculateSubtotal(price: float, quantity: int): float {
    return price * quantity;
}

stock IsEligibleForDiscount(total: float): bool {
    return total >= 500000.0;
}

main() {
    new price: float = 125000.0;
    new quantity: int = 5;

    new subtotal: float = CalculateSubtotal(price, quantity);
    new eligible: bool = IsEligibleForDiscount(subtotal);

    assert(subtotal == 625000.0);
    assert(eligible == true);
}
```

Gaya Pawn Klasik tanpa anotasi tipe tetap didukung, tetapi pemeriksaannya tidak seketat di atas:

```pawn
new quantity = 5;
new Float:price = 125000.0;

stock Float:CalculateSubtotal(Float:price, quantity) {
    return price * quantity;
}
```

## 2. Class dan OOP

`class` menggabungkan data (field) dan fungsi (method) dalam satu tipe.

| Sintaks | Fungsi |
| --- | --- |
| `constructor`, `destructor` | Dijalankan saat instance dibuat dan dihapus |
| `new`, `delete` | Membuat dan menghapus instance |
| `this` | Instance yang sedang dipakai |
| `public`, `private` | Mengatur akses dari luar class |
| `extends` | Mewarisi class lain |
| `interface`, `implements` | Menetapkan method yang wajib dimiliki class |
| `virtual`, `override` | Method yang boleh diganti oleh class turunan |
| `super(...)`, `super.Method(...)` | Memanggil constructor atau method milik parent |

Field boleh memiliki nilai default. Method boleh memiliki parameter bertipe dan tipe kembalian.

### Class dasar

```pawn
class BankAccount {
    public owner: string;
    private balance: int = 0;

    constructor(owner: string, initialBalance: int = 0) {
        this.owner = owner;
        this.balance = initialBalance;
    }

    Deposit(amount: int) {
        if (amount > 0) {
            this.balance += amount;
        }
    }

    Withdraw(amount: int): bool {
        if (amount <= 0 || amount > this.balance) {
            return false;
        }

        this.balance -= amount;
        return true;
    }

    GetBalance(): int {
        return this.balance;
    }
}

main() {
    new account: BankAccount = new BankAccount("Nadia", 100000);

    account.Deposit(50000);
    assert(account.Withdraw(25000) == true);
    assert(account.GetBalance() == 125000);

    delete account;
}
```

`balance` bersifat `private`, sehingga hanya bisa diubah lewat method class.

### Pewarisan

```pawn
class Document {
    title: string;

    constructor(title: string) {
        this.title = title;
    }

    GetTitle(): string {
        return this.title;
    }
}

class Invoice extends Document {
    invoiceNumber: string;

    constructor(title: string, number: string) {
        super(title);
        this.invoiceNumber = number;
    }

    GetInvoiceNumber(): string {
        return this.invoiceNumber;
    }
}

main() {
    new invoice: Invoice =
        new Invoice("Pembelian Perangkat", "INV-2026-001");

    assert(invoice.GetTitle() == "Pembelian Perangkat");
    assert(invoice.GetInvoiceNumber() == "INV-2026-001");

    delete invoice;
}
```

### Virtual method

Saat method `virtual` dipanggil melalui variabel bertipe class induk, yang dijalankan adalah versi milik objek sebenarnya. Perilaku ini disebut dynamic dispatch. Aturan yang sama berlaku untuk `this.Method()` di dalam class induk dan untuk virtual destructor.

```pawn
class Document {
    title: string;

    constructor(title: string) {
        this.title = title;
    }

    virtual GetKind(): string {
        return "Document";
    }

    virtual CalculateFee(amount: int): int {
        return amount;
    }

    Describe(): string {
        return this.GetKind() + ":" + this.title;
    }
}

class Invoice extends Document {
    extra: int = 0;

    constructor(title: string, extra: int) {
        super(title);
        this.extra = extra;
    }

    override GetKind(): string {
        return "Invoice";
    }

    override CalculateFee(amount: int): int {
        return super.CalculateFee(amount) + this.extra;
    }
}

stock EvaluateFee(doc: Document, amount: int): int {
    return doc.CalculateFee(amount); // dynamic dispatch sesuai tipe runtime
}

main() {
    new doc: Document = new Invoice("INV-2026-001", 5000);

    assert(doc.GetKind() == "Invoice");
    assert(doc.Describe() == "Invoice:INV-2026-001");
    assert(EvaluateFee(doc, 100000) == 105000);

    delete doc;
}
```

### Interface

Satu class dapat menerapkan beberapa interface. Interface juga dapat mewarisi interface lain. Compiler memeriksa bahwa semua method yang diwajibkan tersedia.

```pawn
interface Printable {
    Print(): string;
}

interface Discountable {
    GetDiscount(amount: int): int;
}

class Receipt implements Printable, Discountable {
    code: string;
    flatDiscount: int;

    constructor(code: string, flatDiscount: int) {
        this.code = code;
        this.flatDiscount = flatDiscount;
    }

    Print(): string {
        return "Receipt:" + this.code;
    }

    GetDiscount(amount: int): int {
        return (amount > this.flatDiscount) ? this.flatDiscount : amount;
    }
}

stock Render(p: Printable): string {
    return p.Print(); // dynamic dispatch ke class implementor
}

main() {
    new p: Printable = new Receipt("RCP-001", 10000);
    assert(Render(p) == "Receipt:RCP-001");
    delete p;
}
```

## 3. Operator titik

Operator `.` bekerja sesuai tipe di sebelah kirinya:

- Pada instance class: mengakses field atau memanggil method.
- Pada nilai `json`: membaca atau mengubah property.

Akses dapat dirangkai dan digabung dengan indeks array, misalnya `order.items[0].name`.

### Pada class

```pawn
class Product {
    name: string;
    price: int;

    constructor(name: string, price: int) {
        this.name = name;
        this.price = price;
    }

    GetLabel(): string {
        return this.name;
    }
}

class ShoppingCart {
    product: Product;
    quantity: int;

    constructor(product: Product, quantity: int) {
        this.product = product;
        this.quantity = quantity;
    }

    GetTotal(): int {
        return this.product.price * this.quantity;
    }
}

main() {
    new product: Product = new Product("Mechanical Keyboard", 750000);
    new cart: ShoppingCart = new ShoppingCart(product, 2);

    assert(cart.product.name == "Mechanical Keyboard");
    assert(cart.product.GetLabel() == "Mechanical Keyboard");
    assert(cart.GetTotal() == 1500000);

    cart.product.price = 700000;
    assert(cart.GetTotal() == 1400000);

    delete cart;
}
```

Catatan: contoh ini hanya menghapus `cart`. Objek `product` tidak dihapus secara eksplisit.

### Pada JSON

```pawn
main() {
    new order: json = {
        id: "ORD-2026-001",
        customer: {
            name: "Nadia",
            city: "Makassar"
        },
        items: [
            { name: "Keyboard", quantity: 1, price: 350000 },
            { name: "Mouse", quantity: 2, price: 150000 }
        ]
    };

    new customerName: string = order.customer.name;
    new city: string = order.customer.city;
    new firstItem: string = order.items[0].name;

    assert(customerName == "Nadia");
    assert(city == "Makassar");
    assert(firstItem == "Keyboard");

    order.customer.city = "Gowa";
    order.items[0].quantity = 2;

    assert(order.customer.city == "Gowa");
    assert(order.items[0].quantity == 2);
}
```

## 4. JSON

Tipe `json` menyimpan object atau array yang dapat ditulis langsung di dalam kode. Isinya boleh berupa object bersarang, array, string, angka, boolean, dan `null`.

| Operasi | Fungsi |
| --- | --- |
| `data.key`, `data["key"]`, `data[0]` | Membaca atau mengubah nilai |
| `json_push(array, value)` | Menambah elemen array |
| `len(value)` | Menghitung jumlah elemen |
| `json_parse(string)` | Mengubah string menjadi `json` |
| `json_stringify(value)` | Mengubah `json` menjadi string |
| `json_type(value)` | Memeriksa jenis nilai |

### Membuat dan mengubah data

```pawn
main() {
    new order: json = {
        id: "ORD-2026-001",
        customer: {
            name: "Nadia",
            city: "Makassar"
        },
        items: [
            { sku: "KB-01", name: "Keyboard", quantity: 1, price: 350000 },
            { sku: "MS-02", name: "Mouse", quantity: 2, price: 150000 }
        ],
        paid: false
    };

    new customerName: string = order.customer.name;
    new firstItem: string = order.items[0].name;

    order.paid = true;
    order.customer.city = "Gowa";

    json_push(order.items, {
        sku: "PAD-03",
        name: "Mouse Pad",
        quantity: 1,
        price: 50000
    });

    assert(customerName == "Nadia");
    assert(firstItem == "Keyboard");
    assert(order.paid == true);
    assert(len(order.items) == 3);
}
```

### Parsing dan serialisasi

Parsing berarti membaca teks menjadi data. Serialisasi adalah kebalikannya.

```pawn
main() {
    new raw: string =
        "{\"service\":\"inventory\",\"enabled\":true,\"retry\":3}";

    new config: json = json_parse(raw);

    new service: string = config.service;
    new enabled: bool = config.enabled;
    new retry: int = config.retry;

    new output: string = json_stringify(config);

    assert(service == "inventory");
    assert(enabled == true);
    assert(retry == 3);
}
```

### Format `%j` dan `j`

| Dipakai pada | Penulisan | Hasil |
| --- | --- | --- |
| `printf`, `format`, dan fungsi format sejenis | `%j` | Teks JSON. Lebar dan presisi didukung (`%.20j`, `%-15j`); `%%j` mencetak `%j` apa adanya |
| `printf`, `format` untuk satu elemen JSON | `%s`, `%d`, `%i`, `%x`, `%c`, `%f` | Nilai elemen sesuai format. `%s` tanpa tanda kutip |
| `CallLocalFunction`, `SetTimerEx` | `j` | Callback menerima handle `json` langsung |
| `CallRemoteFunction` | `j` | Callback menerima string JSON (`const data[]`), lalu dapat di-`json_parse` |

```pawn
forward OnOrderUpdated(orderId, payload: json);
public OnOrderUpdated(orderId, payload: json) {
    printf("Order #%d: %j (kota=%s, total=%d)\n",
        orderId, payload, payload.city, payload.total);
    return 1;
}

main() {
    new payload: json = { city: "Makassar", total: 350000 };

    // Format string (%j) pada printf / format
    printf("Payload JSON: %j\n", payload);

    // Specifier 'j' pada CallLocalFunction / SetTimerEx (handle JSON langsung)
    CallLocalFunction("OnOrderUpdated", "dj", 101, payload);
}
```

### Engine JSON native (`-V+`)

Dengan opsi [`-V+`](#13-target-runtime--v), operasi JSON dan pembacaan `.env` dijalankan oleh kode C di VM (`amxjson.c`):

- Node JSON disimpan di heap milik VM. Variabel `json<owned>` membebaskan seluruh isinya saat keluar dari scope.
- JSON literal global dimuat ke node C saat pertama kali diakses.
- Ukuran file `.amx` menjadi lebih kecil. Angkanya ada di [lampiran](#lampiran-hasil-benchmark).

Tanpa `-V+`, JSON tetap berfungsi dan dijalankan sebagai kode Pawn di dalam `.amx`.

## 5. Namespace

Namespace mengelompokkan deklarasi agar nama yang sama dari modul berbeda tidak bertabrakan.

**Sintaks:** `namespace Nama { ... }`, lalu akses anggotanya dengan `Nama::anggota`. Namespace boleh bersarang. `using namespace` membawa nama dari namespace ke scope pemakaian.

```pawn
namespace Inventory {
    const MAX_STOCK = 1000;

    stock IsAvailable(stock: int): bool {
        return stock > 0;
    }

    stock CalculateRemaining(current: int, sold: int): int {
        return current - sold;
    }
}

namespace Payment {
    const TAX_RATE = 0.11;

    stock CalculateTax(subtotal: float): float {
        return subtotal * TAX_RATE;
    }
}

main() {
    new available: bool = Inventory::IsAvailable(25);
    new remaining: int = Inventory::CalculateRemaining(25, 4);
    new tax: float = Payment::CalculateTax(200000.0);

    assert(available == true);
    assert(remaining == 21);
    assert(tax == 22000.0);
}
```

## 6. Dynamic Slice

Slice adalah daftar yang panjangnya dapat bertambah saat program berjalan. Cocok untuk data yang jumlahnya belum diketahui, seperti daftar transaksi.

### Sintaks modern (direkomendasikan)

| Sintaks | Fungsi |
| --- | --- |
| `new nama: int[]` / `float[]` / `bool[]` / `any[]` | Deklarasi slice bertipe (mendukung `<owned>` dan `<borrowed>`) |
| `new nama: int[] = [10, 20, 30]` / `[]` | Inisialisasi slice dengan literal array |
| `new nama = slice(10, 20, 30)` / `slice()` | Membuat slice dengan inferensi tipe otomatis |
| `make(int[], len)` / `make(int[], len, cap)` | Membuat slice dengan panjang dan kapasitas awal |
| `s.push(value, ...)` | Menambah satu atau lebih elemen langsung ke `s` |
| `s.pop()` | Menghapus dan mengembalikan elemen terakhir |
| `s.clear()` | Mengosongkan elemen tanpa membebaskan kapasitas |
| `s.len()` / `s.cap()` / `s.isEmpty()` | Panjang, kapasitas, dan cek apakah kosong |
| `s.first()` / `s.last()` | Mengambil elemen pertama atau terakhir |
| `s.reserve(min_cap)` | Menyiapkan kapasitas minimum secara langsung |
| `s.shrink()` | Menyamakan kapasitas dengan panjang (`shrink_to_fit`) |
| `s.clone()` | Membuat salinan independen (`<owned>`-compatible) |
| `dst.copyFrom(src)` | Menyalin elemen dari `src` ke `dst` |
| `s[start:end]` | Mengambil sub-slice |

Slice dapat menjadi parameter (`fn(items: int[])`) dan nilai kembalian fungsi (`fn(): int[]` atau `fn(): int[]<owned>`).

### Sintaks klasik (tetap didukung)

Sintaks gaya Go sebelumnya tetap didukung penuh untuk kompatibilitas mundur:

| Sintaks | Padanan modern |
| --- | --- |
| `new []nama`, `new Float:[]nama` | `new nama: int[]`, `new nama: float[]` |
| `[]{1, 2, 3}`, `[]{}` | `[1, 2, 3]`, `[]`, `slice(1, 2, 3)` |
| `make([]T, len[, cap])` | `make(T[], len[, cap])` |
| `s = append(s, val)` | `s.push(val)` |
| `len(s)`, `cap(s)` | `s.len()`, `s.cap()` |
| `s = reserve(s, min_cap)` | `s.reserve(min_cap)` |
| `s = shrink_to_fit(s)` | `s.shrink()` |
| `copy(dst, src)` | `dst.copyFrom(src)` |
| `stock Sum([]s)`, `stock []MakeRange(n)` | `stock Sum(s: int[])`, `stock MakeRange(n: int): int[]` |

### Menambah dan mengelola elemen

```pawn
stock Sum(items: int[]): int {
    new total = 0;
    for (new i = 0; i < items.len(); i++) {
        total += items[i];
    }
    return total;
}

main() {
    new transactions: int[] = [120000, 75000, 250000];

    transactions.push(50000);
    transactions.push(90000);

    assert(transactions.len() == 5);
    assert(transactions.first() == 120000);
    assert(transactions.last() == 90000);
    assert(Sum(transactions) == 585000);

    new lastTx: int = transactions.pop();
    assert(lastTx == 90000);
    assert(transactions.len() == 4);
}
```

### Sub-slice, ownership, dan clone

**Perhatian:** sub-slice berbagi memori dengan slice asal. Mengubah elemen sub-slice juga mengubah slice asal. Gunakan `.clone()` untuk membuat salinan yang benar-benar terpisah.

```pawn
main() {
    new values: int[]<owned> = make(int[], 3, 8);

    values[0] = 10;
    values[1] = 20;
    values[2] = 30;

    new middle: int[] = values[1:3];
    middle[0] = 99;

    // Sub-slice berbagi backing storage dengan values.
    assert(values[1] == 99);
    assert(values.len() == 3);
    assert(values.cap() == 8);

    // Clone menghasilkan salinan independen.
    new independent: int[]<owned> = values.clone();
    independent.push(40);
    assert(values.len() == 3);
    assert(independent.len() == 4);
}
```

## 7. Ownership dan Borrowing

Ownership menentukan variabel mana yang bertanggung jawab atas sebuah resource (misalnya objek atau JSON). Compiler memeriksa aturannya sebelum program dijalankan. Fitur ini hanya aktif pada kode yang memakai anotasi ownership.

| Anotasi atau operasi | Arti |
| --- | --- |
| `<owned>` | Pemilik resource |
| `<borrowed>` | Meminjam resource milik pemilik lain |
| `<borrowed, const>` | Pinjaman hanya untuk membaca |
| `<borrowed, mut>` | Pinjaman eksklusif yang boleh mengubah |
| `&mut value` | Membuat pinjaman yang boleh mengubah |
| `move(value)` | Memindahkan kepemilikan. Variabel asal tidak boleh dipakai lagi |
| `clone(value)` | Membuat salinan independen (mendukung semua tipe: `json`, `string`, slice, class/interface, serta tipe nilai seperti `int`, `float`, `bool`, `any`) |
| `delete value` | Menghapus resource |

### Aturan scope

- Variabel lokal `<owned>` non-`static` dibersihkan otomatis saat scope berakhir, dalam urutan terbalik.
- Variabel `<owned>` global atau `static` tetap hidup sampai di-`delete` atau di-`move()`.
- Variabel `<borrowed>` terikat pada scope.

### Error yang umum

Kode error ownership berada pada rentang 300 sampai 325. Contohnya:

| Error | Penyebab |
| --- | --- |
| `306` | Pinjaman hidup lebih lama daripada pemiliknya |
| `313` | `<borrowed>` dideklarasikan sebagai global atau `static` |
| `320` | Fungsi mengembalikan `<borrowed>` |

Compiler juga menolak pemakaian setelah `move`, konflik pinjaman `mut`, dan penghapusan resource yang sedang dipinjam.

### Memindahkan kepemilikan

```pawn
class Report {
    title: string;

    constructor(title: string) {
        this.title = title;
    }

    GetTitle(): string {
        return this.title;
    }
}

stock CreateReport(title: string): Report<owned> {
    new report: Report<owned> = new Report(title);
    return move(report);
}

stock ReadReport(report: Report<borrowed, const>): string {
    return report.GetTitle();
}

stock ArchiveReport(report: Report<owned>): string {
    new title: string = report.GetTitle();
    return title;
}

main() {
    new source: Report<owned> = CreateReport("Laporan Penjualan");

    // Borrow untuk membaca tanpa mengambil ownership.
    new title: string = ReadReport(source);
    assert(title == "Laporan Penjualan");

    // Ownership dipindahkan ke ArchiveReport.
    new archivedTitle: string = ArchiveReport(move(source));
    assert(archivedTitle == "Laporan Penjualan");

    // source tidak boleh digunakan lagi sebagai owner setelah move.
}
```

### Meminjam

```pawn
class InventoryItem {
    quantity: int;

    constructor(quantity: int) {
        this.quantity = quantity;
    }

    GetQuantity(): int {
        return this.quantity;
    }
}

main() {
    new item: InventoryItem<owned> = new InventoryItem(10);

    {
        new readOnly: InventoryItem<borrowed, const> = item;
        assert(readOnly.GetQuantity() == 10);
    }

    {
        new editable: InventoryItem<borrowed, mut> = &mut item;
        editable.quantity = 15;
    }

    // Setelah mutable borrow berakhir, owner dapat digunakan kembali.
    assert(item.GetQuantity() == 15);
}
```

### Global dan lokal

```pawn
new g_activeItem: InventoryItem<owned>;                    // Valid: owned global
new g_config: json<owned> = { currency: "IDR", tax: 11 };  // Valid: owned JSON global
// new g_badRef: InventoryItem<borrowed>;                  // Error 313: borrowed tidak boleh global

stock InitializeStore() {
    g_activeItem = new InventoryItem(100);
    {
        new localTemp: InventoryItem<owned> = new InventoryItem(5);
        new ref: InventoryItem<borrowed> = g_activeItem;
        assert(ref.GetQuantity() == 100);
        assert(localTemp.GetQuantity() == 5);
    } // localTemp otomatis di-destroy di sini; g_activeItem tetap hidup
}

stock ShutdownStore() {
    assert(g_activeItem.GetQuantity() == 100);
    delete g_activeItem; // Cleanup eksplisit untuk global owned
}
```

### Batasan

- Anotasi ownership pada field class belum didukung.
- Native function yang menerima resource by-reference memerlukan kontrak ownership.

## 8. Inline function bersarang

`__inline` mendeklarasikan fungsi kecil di dalam fungsi lain. Fungsi ini dapat membaca dan mengubah variabel milik fungsi luarnya (scope capture), sehingga variabel tersebut tidak perlu dikirim sebagai parameter. Nested inline dan rekursi inline juga tercakup dalam file test.

```pawn
main() {
    new minimum = 10000;
    new maximum = 1000000;
    new accepted = 0;

    __inline IsValid(value) {
        return value >= minimum && value <= maximum;
    }

    __inline Process(value) {
        if (IsValid(value)) {
            accepted++;
        }
    }

    Process(25000);
    Process(5000);
    Process(75000);
    Process(1500000);

    assert(accepted == 2);
}
```

## 9. Diagnostik compiler

Compiler menampilkan pesan error dengan konteks tambahan:

- Nama file dan nomor baris.
- Catatan (note) yang memberi petunjuk tambahan.
- Ringkasan jumlah error dan warning, durasi kompilasi, serta status cache.
- Output JSON untuk editor, IDE, atau pipeline otomatis.

Kode berikut menghasilkan error tipe karena `int` diberi `string`:

```pawn
stock SetQuantity(quantity: int) {
    // ...
}

main() {
    SetQuantity("ten");
}
```

Ilustrasi output JSON (bentuk pastinya dapat berbeda antarversi):

```json
{
    "severity": "error",
    "code": 94,
    "message": "type mismatch: expected \"int\", but found \"string\"",
    "file": "invoice.pwn",
    "line": 6
}
```

## 10. Compiler cache

`#pragma cache_point` menandai titik tempat compiler menyimpan hasil kerjanya ke file `.pch` di folder `.pawn-cache/`. Data yang disimpan mencakup tabel simbol, tag, library, dan hasil preprocessing.

```pawn
#include <console>

#define APP_VERSION "1.0.0"

stock GetApplicationVersion(): string {
    return APP_VERSION;
}

#pragma cache_point

main() {
    new version: string = GetApplicationVersion();
    printf("Application version: %s\n", version);
}
```

Cache dapat mempercepat kompilasi proyek besar yang bagian awalnya jarang berubah. Kecepatan ini tidak dijamin, karena cache dibuat ulang jika input berubah.

## 11. Baca dan tulis file

`readFile` dan `writeFile` tersedia tanpa `#include <file>` atau plugin.

| Fungsi | Hasil |
| --- | --- |
| `readFile(path)` | Seluruh isi file sebagai `string`; `""` jika file tidak ditemukan |
| `writeFile(path, content)` | `true` jika berhasil, `false` jika file gagal dibuka |

`writeFile` menerima `string`, array karakter, `int`, `float`, `bool`, dan `json` (diubah otomatis menjadi teks).

Hasil `readFile` mengikuti tipe tujuannya:

- Tujuan bertipe `json` (variabel, nilai kembalian, atau parameter): file di-parse otomatis. File JSON menjadi object atau array. File `.env` menjadi object, sehingga bisa diakses dengan `env.PORT` atau `env["DB_HOST"]`.
- Tujuan bertipe `string` atau `any`: isi file dibiarkan sebagai teks mentah.

Parser `.env` mendukung komentar `#`, awalan `export`, string berkutip, serta nilai `int`, `float`, `bool`, dan `null`.

```pawn
main() {
    // 1. Menulis dan membaca file JSON secara langsung
    new payload: json = {
        app: "InventoryService",
        port: 8080,
        debug: true
    };
    writeFile("data.json", payload);

    new jsonData: json = readFile("data.json");
    new appName: string = jsonData.app;
    new port: int = jsonData.port;
    assert(appName == "InventoryService");
    assert(port == 8080);

    // 2. Membaca file .env otomatis menjadi object
    writeFile(".env", "# Konfigurasi\nAPP_ENV=production\nPORT=8080\nDEBUG=true\n");
    new env: json = readFile(".env");
    new mode: string = env.APP_ENV;
    new envPort: int = env.PORT;
    new isDebug: bool = env.DEBUG;
    assert(mode == "production");
    assert(envPort == 8080);
    assert(isDebug == true);

    // 3. Membaca file teks biasa (.txt) sebagai string mentah
    writeFile("notes.txt", "Catatan harian");
    new notes: string = readFile("notes.txt");
}
```

Di balik layar, fitur ini memakai `fopen`, `fread`, `fwrite`, dan `fclose` standar AMX/SA-MP melalui alias internal, sehingga nama simbolnya tidak bentrok dengan `<file>` atau `<a_samp>`.

## 12. Async, Await, dan Task

Fungsi `async` mengembalikan `Task`, yaitu "janji" bahwa hasilnya akan tersedia. `await` mengambil hasil tersebut.

**Penting:** kemampuan menjeda dan menjalankan beberapa pekerjaan secara bergantian hanya ada pada build `-V+` di `amxrun` atau `pawnruns`. Pada build default, kode tetap berjalan tetapi secara berurutan. Lihat [Target runtime](#13-target-runtime--v).

### Aturan

- `async` dapat dipakai pada fungsi biasa, `stock`, `public`, `static`, `forward`, dan method class.
- `await` memulihkan tipe asli hasil (`int`, `float`, `bool`, `string`, `json`, class, atau `any`).
- Pada `-V+`, `await` pada `Task` yang belum selesai menjeda fungsi tersebut. Fungsi lain dapat berjalan, lalu eksekusi dilanjutkan setelah hasil siap.
- Lupa menulis `await` menghasilkan `error 094`, contohnya `new total: int = FetchSubtotal(5);`.
- `async`, `await`, dan `delay` adalah kata kunci kontekstual. Kode lama yang memakai nama itu untuk variabel atau fungsi tetap valid.

### Fungsi bawaan

| Fungsi | Return | Kegunaan |
| --- | --- | --- |
| `delay(ms)` | `Task` | Selesai setelah `ms` milidetik |
| `readFileAsync(path)` | `Task` | Membaca file di thread terpisah |
| `writeFileAsync(path, content)` | `Task` | Menulis file di thread terpisah |
| `task_new()` | `Task` | Membuat `Task` yang belum selesai (pending) |
| `task_resolved(val)` | `Task` | Membuat `Task` yang langsung selesai |
| `task_resolve(t, val)` | `bool` | Menyelesaikan `Task` dengan nilai |
| `task_reject(t, msg)` | `bool` | Menggagalkan `Task` dengan pesan error |
| `task_is_done(t)` | `bool` | Sudah selesai atau gagal |
| `task_is_ok(t)` | `bool` | Selesai tanpa gagal |
| `task_error(t)` | `string` | Pesan error dari `Task` yang gagal |

### Contoh dasar

```pawn
class InvoiceService {
    taxRate: int = 11;

    async CalculateTotal(subtotal: int): int {
        return subtotal + (subtotal * this.taxRate) / 100;
    }
}

async FetchSubtotal(orderId: int): int {
    return orderId * 50000;
}

async FetchCustomer(orderId: int): string {
    return (orderId == 1) ? "Nadia" : "Guest";
}

async FetchSummary(orderId: int): json {
    new subtotal: int = await FetchSubtotal(orderId);
    new customer: string = await FetchCustomer(orderId);
    new summary: json = {
        orderId: orderId,
        customer: customer,
        subtotal: subtotal
    };
    return summary;
}

main() {
    // 1. Memanggil fungsi async dengan await
    new summary: json = await FetchSummary(1);
    new name: string = summary.customer;
    assert(name == "Nadia");

    // 2. Chaining await dalam ekspresi aritmetika
    new combined: int = await FetchSubtotal(1) + await FetchSubtotal(2);
    assert(combined == 150000);

    // 3. Method async di dalam class
    new svc: InvoiceService = new InvoiceService();
    new grandTotal: int = await svc.CalculateTotal(100000);
    assert(grandTotal == 111000);

    // 4. Deferred Task (pending -> resolved / rejected)
    new pending: Task = task_new();
    assert(task_is_done(pending) == false);
    assert(task_resolve(pending, 42) == true);
    assert(task_is_ok(pending) == true);
    new val: int = await pending;
    assert(val == 42);

    new failed: Task = task_new();
    task_reject(failed, "connection timeout");
    assert(task_is_ok(failed) == false);
    new err: string = task_error(failed);
    assert(err == "connection timeout");
}
```

### Beberapa pekerjaan sekaligus dan `SetTimer`

Pada `amxrun`, callback `SetTimer` dapat memanggil `task_resolve` untuk melanjutkan fungsi yang sedang menunggu.

```pawn
async Worker(id: int, waitMs: int): int {
    await delay(waitMs);
    return id * 100;
}

new g_pendingTask: Task;

forward OnTimerComplete();
public OnTimerComplete() {
    task_resolve(g_pendingTask, 777);
    return 1;
}

main() {
    // 1. Dua coroutine berjalan bersamaan (Worker 2 selesai lebih dulu di 30ms)
    new w1: Task = Worker(1, 120);
    new w2: Task = Worker(2, 30);
    new r1: int = await w1;
    new r2: int = await w2;
    assert(r1 == 100 && r2 == 200);

    // 2. Unified Event Loop (amxrun): SetTimer membangunkan coroutine yang sedang await
    g_pendingTask = task_new();
    SetTimer("OnTimerComplete", 40, false);
    new timerVal: int = await g_pendingTask;
    assert(timerVal == 777);
}
```

### Cara kerja internal

Modul `amxasync` menyimpan stack dan register saat fungsi dijeda, lalu memulihkannya (`AMX_ERR_SLEEP`, `AMX_EXEC_CONT`, `AMX_EXEC_ADDR`). Variabel lokal, `this`, loop, dan pemanggilan bersarang tetap utuh. Tidak ada opcode baru, sehingga format AMX tetap versi 8.

## 13. Target runtime (-V)

Opsi `-V` menentukan di mana file `.amx` akan dijalankan.

| Opsi | Berjalan di | Cara kerja |
| --- | --- | --- |
| `-V-` (default) | `omp-server`, `samp-server`, `amxrun`, `pawnruns` | Semua runtime tambahan ditulis sebagai kode Pawn di dalam `.amx`. Tidak perlu plugin |
| `-V+` | `amxrun`, `pawnruns` | Memakai native khusus (`__rt_*`, `__str_*`, `__slice_*`, `__json_*`, `__oop_*`, `__vm_*`). File lebih kecil dan lebih cepat |

Jika ragu, pakai default.

```bash
# 1. Default (-V-): langsung jalan di omp-server / samp-server tanpa plugin
pawncc gamemodes/index.pwn -O1

# 2. Mode VM-Native (-V+): akselerasi C penuh untuk amxrun / pawnruns
pawncc -V+ -O1 script.pwn
amxrun script.amx
```

### Bagian yang dijalankan VM pada `-V+`

| Komponen | Perubahan |
| --- | --- |
| Heap (`amxrt.c`, `amx.c`) | Array statis `__rt_heap[65536]` (sekitar 256 KB) diganti heap C. Maksimal 16.383 blok aktif, 128 KB per blok |
| JSON dan `.env` (`amxjson.c`) | Parser, serializer, clone, dan destroy berjalan dalam C |
| `string` dan slice (`amxrt.c`) | Operasi memori C dengan pemeriksaan batas (`AMX_ERR_BOUNDS`) |
| Async (`amxasync.c`, `compat.c`) | Satu event loop untuk `await`, `delay`, `SetTimer`, dan operasi file |
| Method `virtual` | Pencarian lewat tabel (vtable) dengan waktu konstan, menggantikan rantai `if/else` |

### Pemecahan masalah: `Function not registered`

Gejala: `omp-server` atau `samp-server` melaporkan native `__vm_*` atau `__json_*` tidak terdaftar, padahal Anda tidak memakai `-V+`.

1. Pastikan `pawncc.exe` **dan** `pawnc.dll` sama-sama versi terbaru.
2. Periksa compiler mana yang dipakai dengan `where.exe pawncc`. `PATH` atau `.vscode/tasks.json` bisa mengarah ke versi lama. Gunakan path lengkap, misalnya `${workspaceFolder}/qawno/pawncc.exe`.
3. Kompilasi ulang file `.amx`. Hapus `.pawn-cache/` jika memakai `#pragma cache_point`.

## 14. Optimasi dan laporan ukuran

| Opsi | Fungsi |
| --- | --- |
| `-O1`, `-O2` | Mengaktifkan optimasi |
| `-Os` | Mengutamakan ukuran file kecil. Simbol debug dihapus; pemeriksaan batas array dan `assert` tetap ada |
| `--size-report[=N\|all]` | Menampilkan ukuran tiap segmen, statistik optimasi, dan fungsi terbesar (default 15) |

```bash
# Menampilkan laporan ukuran AMX & penghematan optimasi (top 10 fungsi)
pawncc -O1 --size-report=10 gamemodes/index.pwn

# Mengompilasi dengan mode optimasi ukuran AMX (-Os)
pawncc -Os gamemodes/index.pwn
```

### Yang dilakukan optimizer

- **Hapus kode mati:** fungsi yang tidak pernah terjangkau dibuang, termasuk yang saling memanggil. `public`, `native`, `main`, `@entry`, dan fungsi yang dirujuk tetap disimpan.
- **Hitung konstanta:** operasi seperti `x*1` atau `x+0` disederhanakan, dan cabang yang tidak mungkin dijalankan dibuang. Efek samping ekspresi tetap dijalankan.
- **Rapikan alur program:** lompatan berlebih dan kode setelah `return` atau `break` dihapus (`warning 225` tetap muncul).
- **Devirtualisasi:** method `virtual` dipanggil langsung jika tipe objek sudah pasti saat kompilasi.
- **Cleanup ownership:** instruksi pembersihan yang tidak diperlukan dikurangi.

## Kompatibilitas dengan Pawn Klasik

Proyek lama tidak perlu ditulis ulang. Kedua gaya dapat dipakai berdampingan sesuai dukungan masing-masing fitur.

Gaya klasik:

```pawn
new counter = 0;

stock AddLegacy(a, b) {
    return a + b;
}
```

Gaya dengan tipe:

```pawn
new counter: int = 0;

stock AddModern(a: int, b: int): int {
    return a + b;
}
```

## Perbandingan dengan library

| Kebutuhan | Library yang ada | Di compiler ini |
| --- | --- | --- |
| Tipe dan string dinamis | PawnPlus menyediakan tipe saat runtime | Tipe diperiksa saat kompilasi |
| Struktur data berobjek | PawnPlus menyediakan reflection dan dynamic structures | `class` dengan pemeriksaan member |
| JSON | [pawn-json](https://github.com/Southclaws/pawn-json) memakai node dan pemanggilan fungsi | Literal dan operator titik |
| Pengelompokan kode | Include dan awalan nama, termasuk pada YSI | `namespace` |
| Koleksi dinamis | PawnPlus (list, map), YSI (`y_iterate`, `y_hashmap`) | Slice. Tidak menggantikan map atau linked list |
| Pembersihan memori | Garbage collector PawnPlus untuk tipe tertentu | Ownership, diperiksa saat kompilasi |
| Fungsi lokal | `y_inline` dari YSI untuk callback | `__inline` dengan scope capture; mekanismenya berbeda |

API dan ABI library tersebut tidak sama dengan fitur di sini.

Contoh membaca data dengan `pawn-json`:

```pawn
// Pola library pawn-json:
new Node:customer;
new name[64];

JSON_GetObject(order, "customer", customer);
JSON_GetString(customer, "name", name);
```

Padanannya:

```pawn
// Pola Pawn yang Sudah Dimodifikasi:
new name: string = order.customer.name;
```

Contoh membangun data dengan `pawn-json`:

```pawn
// Pola library pawn-json:
new Node:order = JSON_Object(
    "customer",
    JSON_Object(
        "name", JSON_String("Nadia")
    ),
    "total",
    JSON_Int(350000)
);

new Node:customer;
new customerName[64];

JSON_GetObject(order, "customer", customer);
JSON_GetString(customer, "name", customerName);
```

Padanannya:

```pawn
// Pola Pawn yang Sudah Dimodifikasi:
new order: json = {
    customer: {
        name: "Nadia"
    },
    total: 350000
};

new customerName: string = order.customer.name;
```

## Lampiran: hasil benchmark

Angka berikut berasal dari dokumentasi proyek dan belum diuji ulang dalam penyusunan dokumen ini.

### Runtime VM

Lingkungan: `pawncc -O1`, `amxrun -v`, Windows 11 64-bit, Intel Core i7-11800H.

| Pengujian | Sebelum | Sesudah (VM native) |
| --- | --- | --- |
| Segmen kode `json_basic.amx` | 39,152 B | 10,364 B (-73,5%) |
| Segmen DATA `json_basic.amx` | 265,424 B | 2,968 B (-98,9%) |
| Total memori `json_basic.amx` | 321,080 B | 30,472 B (-90,5%) |
| Waktu eksekusi `json_basic.amx` | 0.006 s | 0.001 s |
| 50.000 `json_stringify` (4,05 juta karakter) | Gagal di sekitar iterasi 700 | 125 ms |
| 50.000 concat, `==`, dan free string | Gagal (heap habis) | 31 ms |
| 10.000 `append` pada `[]int` | Loop per cell | < 1 ms |
| 100.000 panggilan interface `virtual` | Rantai `if/else` | 16 ms |
| 5 worker x 100 ms dan file async | > 500 ms | 125 ms |
| `SetTimer` 40 ms dengan `await` | Terpisah | 58 ms |
| Test `ctest -C Release` | 56/56 lulus | 58/58 lulus (11,68 s) |

Sebagian kode pengujian:

```pawn
async Worker(id: int, ms: int): int {
    await delay(ms);
    return id * 10;
}

main() {
    // 50.000 iterasi JSON parse + read + mutate + owned C free
    new t0 = GetTickCount();
    new total = 0;
    for (new i = 0; i < 50000; i++) {
        new doc: json<owned> = json_parse(
            "{\"order\":101,\"customer\":{\"name\":\"Nadia\",\"tier\":3},\"items\":[10,20,30],\"paid\":true}"
        );
        new tier: int = doc.customer.tier;
        new item2: int = doc.items[2];
        doc.paid = false;
        total += tier + item2;
    }
    printf("BENCH_JSON_PARSE: 50000 iters in %d ms (checksum=%d)\n", GetTickCount() - t0, total);

    // 5 worker concurrent x 100ms delay (sekuensial = 500ms)
    new t2 = GetTickCount();
    new w1: Task = Worker(1, 100);
    new w2: Task = Worker(2, 100);
    new w3: Task = Worker(3, 100);
    new w4: Task = Worker(4, 100);
    new w5: Task = Worker(5, 100);
    new sum: int = (await w1) + (await w2) + (await w3) + (await w4) + (await w5);
    printf("BENCH_ASYNC: 5x100ms concurrent in %d ms (sum=%d)\n", GetTickCount() - t2, sum);
}
```

### Optimasi compiler

| Workload | Baseline | Sesudah `-O1` | Sesudah `-Os` |
| --- | ---: | ---: | ---: |
| `ownership_basic` (`-d0`, baseline `-O1`) | 75,564 B | 70,345 B | 70,595 B |
| `json_basic` (`-d0`, baseline `-O1`) | 77,532 B | 76,266 B | 76,246 B |
| `const_prop_fold` (`-d0`, baseline `-O0`) | 421 B | 295 B | 292 B |
| `cfg_opt` (`-d0`, baseline `-O0`) | 350 B | 301 B | 298 B |
| Gamemode besar (baseline `-O1`, sesudah `-d1 -O1`) | 12,478,811 B | 12,478,811 B | 12,470,326 B |
| 200.000 panggilan OOP (baseline `-O0`) | 31 ms | 15 ms | 15 ms |

Kompilasi gamemode besar memakan 6,73 s, atau 68 ms saat cache terpakai.

## Sumber rujukan

- [CompuPhase: The Pawn language](https://www.compuphase.com/pawn/)
- [CompuPhase: Fitur bahasa Pawn](https://www.compuphase.com/pawn/pawnfeatures.htm)
- [Pawn Language Guide: Data dan deklarasi](https://github.com/daddyDOT/pawn-lang-md/blob/main/open.mp/pawn-lang/chapters/03-Data-and-declarations.md)
- [Pawn Language Guide: Rationale](https://doc.eze.io/_media/ezeio2/pawn_language_guide.pdf)
- [Southclaws/pawn-json](https://github.com/Southclaws/pawn-json), [README](https://github.com/Southclaws/pawn-json/blob/master/README.md), [json.inc](https://github.com/Southclaws/pawn-json/blob/master/json.inc)
- [IS4Code/PawnPlus](https://github.com/IS4Code/PawnPlus)
- [pawn-lang/YSI-Includes](https://github.com/pawn-lang/YSI-Includes), [y_inline](https://github.com/pawn-lang/YSI-Includes/blob/5.x/YSI_Coding/y_inline.inc)