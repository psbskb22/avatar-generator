import 'package:avatar_generator/app/constants/constants.dart';
import 'package:avatar_generator/app/helper/custom_data_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;

class AvatarGeneratorCubit extends Cubit<CustomDataState> {
  AvatarGeneratorCubit() : super(CustomNoDataState());

  getAvatar({String? avatarStyle, String? name}) async {
    emit(CustomDataLoadingState());
    avatarStyle ??= CommonConstant.avatarStyle.first;
    name ??= '';
    String avatarUrl =
        'https://api.dicebear.com/7.x/$avatarStyle/svg?seed=$name';
    var response = await http.get(Uri.parse(avatarUrl));
    if (response.statusCode != 200) {
      return emit(CustomErrorDataState(error: 'Failed to load the avatar.'));
    }
    return emit(CustomHasDataState(
        data: AvatarData(name: name, style: avatarStyle, url: avatarUrl)));
  }
}

class AvatarData {
  final String name;
  final String style;
  final String url;

  AvatarData({required this.name, required this.style, required this.url});
}
