import 'package:path_provider/path_provider.dart';
import 'package:path_provider_linux/path_provider_linux.dart';
void main() async {
  PathProviderLinux.registerWith();
  var dir = await getApplicationDocumentsDirectory();
  print(dir.path);
}
