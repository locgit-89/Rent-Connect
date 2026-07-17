import 'package:flutter/material.dart';

/// Dung chung cho cac man hinh can tu tai lai du lieu khi quay ve (vd
/// MapScreen sau khi chu nha them phong o mot stack khac roi pop ve day -
/// Loi 2/3). Dang ky trong MaterialApp.navigatorObservers (main.dart).
final routeObserver = RouteObserver<ModalRoute<void>>();
