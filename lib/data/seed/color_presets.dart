/// 23 pilihan warna bawaan untuk koleksi benang.
///
/// Dipakai sebagai pilihan cepat di pemilih warna dan sebagai target
/// pencocokan oleh pelacak warna dari foto. Pengguna tetap bisa memilih
/// warna bebas lewat kode hex sendiri.
class ColorPreset {
  const ColorPreset(this.name, this.hex);

  final String name;

  /// Kode hex 6 digit, mis. "#8A9A5B".
  final String hex;

  int get red => int.parse(hex.substring(1, 3), radix: 16);
  int get green => int.parse(hex.substring(3, 5), radix: 16);
  int get blue => int.parse(hex.substring(5, 7), radix: 16);
}

const List<ColorPreset> colorPresets = [
  ColorPreset('Putih', '#FFFFFF'),
  ColorPreset('Krem', '#F5E6CA'),
  ColorPreset('Kuning', '#F4D03F'),
  ColorPreset('Kuning mustard', '#C9A227'),
  ColorPreset('Oranye', '#E67E22'),
  ColorPreset('Peach', '#F6C6A4'),
  ColorPreset('Merah', '#C0392B'),
  ColorPreset('Merah bata', '#A94442'),
  ColorPreset('Merah muda', '#F28FB2'),
  ColorPreset('Magenta', '#C2185B'),
  ColorPreset('Ungu', '#8E44AD'),
  ColorPreset('Ungu muda', '#B39DDB'),
  ColorPreset('Biru', '#2E5FA3'),
  ColorPreset('Biru muda', '#85C1E9'),
  ColorPreset('Biru dongker', '#1B2A4A'),
  ColorPreset('Tosca', '#16A085'),
  ColorPreset('Hijau sage', '#8A9A5B'),
  ColorPreset('Hijau daun', '#2E8B57'),
  ColorPreset('Hijau tua', '#1E5631'),
  ColorPreset('Cokelat', '#6F4E37'),
  ColorPreset('Cokelat tua', '#4B3621'),
  ColorPreset('Abu-abu', '#9E9E9E'),
  ColorPreset('Hitam', '#1A1A1A'),
];
