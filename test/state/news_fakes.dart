import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/account/contract_content_api.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/content.dart';

/// A [ContractContentApi] answering canned events and news.
final class FakeContentApi implements ContractContentApi {
  FakeContentApi({this.eventList = const [], this.newsList = const [], this.failure});

  List<ContractEvent> eventList;
  List<NewsItem> newsList;

  /// Thrown by every call when set.
  AppFailure? failure;
  var eventCalls = 0;
  var newsCalls = 0;

  @override
  String get contract => 'toulouse';

  @override
  Future<ApiPage<ContractEvent>> events({int page = 0, int size = 100}) async {
    eventCalls++;
    if (failure != null) throw failure!;
    return ApiPage(items: eventList);
  }

  @override
  Future<List<NewsItem>> news({String platform = 'MOBILE'}) async {
    newsCalls++;
    if (failure != null) throw failure!;
    return newsList;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
