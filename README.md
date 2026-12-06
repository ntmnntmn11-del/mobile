# АМТ — Монгол хоолны жор

Flutter ашиглан хийсэн монгол хоолны жорын апп. Android, Windows болон web дээр ажиллана.

## Утаснаас нээх

GitHub Pages байршуулалт дууссаны дараа аппыг [https://ntmnntmn11-del.github.io/mobile/](https://ntmnntmn11-del.github.io/mobile/) хаягаар нээнэ. Утасны камераар QR код уншуулахад энэ хаяг руу орно.

![АМТ web аппын QR код](assets/amt-web-qr.png)

## Web хувилбарыг локал ажиллуулах

```sh
flutter pub get
flutter run -d chrome
```

## Web build

```sh
flutter build web --release --base-href /mobile/
```

`main` салбар руу push хийхэд GitHub Actions автоматаар GitHub Pages-д байршуулна.
