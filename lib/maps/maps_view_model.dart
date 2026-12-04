import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'location_model.dart';

enum LocationStatus {
  idle,
  loading,
  ready,
  serviceDisabled,
  denied,
  deniedForever,
  timedOut,
  failed,
}

class MapsViewModel extends ChangeNotifier {
  MapsViewModel([this._model = const LocationModel()]);

  final LocationModel _model;
  bool _disposed = false;
  LocationStatus _status = LocationStatus.idle;
  LatLng? _location;

  LocationStatus get status => _status;
  LatLng? get location => _location;

  Future<LatLng?> locate() async {
    if (_disposed || _status == LocationStatus.loading) return null;
    _location = null;
    _setStatus(LocationStatus.loading);

    try {
      if (!await _model.isServiceEnabled()) {
        _setStatus(LocationStatus.serviceDisabled);
        return null;
      }
      if (_disposed) return null;

      var permission = await _model.checkPermission();
      if (_disposed) return null;
      if (permission == LocationPermission.denied) {
        permission = await _model.requestPermission();
      }

      if (_disposed) return null;
      switch (permission) {
        case LocationPermission.denied:
        case LocationPermission.unableToDetermine:
          _setStatus(LocationStatus.denied);
          return null;
        case LocationPermission.deniedForever:
          _setStatus(LocationStatus.deniedForever);
          return null;
        case LocationPermission.always:
        case LocationPermission.whileInUse:
          _location = await _model.currentLocation();
          _setStatus(LocationStatus.ready);
          return _location;
      }
    } on TimeoutException {
      _setStatus(LocationStatus.timedOut);
      return null;
    } on LocationServiceDisabledException {
      _setStatus(LocationStatus.serviceDisabled);
      return null;
    } catch (_) {
      _setStatus(LocationStatus.failed);
      return null;
    }
  }

  Future<bool> openSettings() async {
    try {
      return await (_status == LocationStatus.serviceDisabled
          ? _model.openLocationSettings()
          : _model.openAppSettings());
    } catch (_) {
      return false;
    }
  }

  void _setStatus(LocationStatus status) {
    if (_disposed) return;
    _status = status;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
