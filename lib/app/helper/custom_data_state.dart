class CustomDataState {}

class CustomNoDataState extends CustomDataState {}

class CustomDataLoadingState extends CustomDataState {}

class CustomHasDataState extends CustomDataState {
  final dynamic data;
  CustomHasDataState({required this.data});
}

class CustomErrorDataState extends CustomDataState {
  final String error;
  CustomErrorDataState({required this.error});
}
