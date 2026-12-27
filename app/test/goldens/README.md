# Golden screenshots

Authoritative golden bytes `<name>.png.b64` (base64 text) mein hain —
comparator (`../flutter_test_config.dart`) inhe decode karke compare
karta hai. PNG files sirf visual preview hain aur `.b64` se peeche ho
sakti hain; test PNG nahi padhta jab `.b64` maujood ho.

Wajah: repo ka push route text-only hai, binary PNG push nahi hota
(v3.13.0 release CI isi wajah se fail hua tha — naye PNG local par
reh gaye, CI purane goldens se compare karta raha).

Golden update:

```sh
flutter test test/design_tokens_visual_test.dart --update-goldens
dart run tool/encode_goldens.dart
```

PNG aankh se check karke `.png.b64` push karo.
