import '../utils/app_constants.dart';
import 'api_service.dart';

class GeoItem {
  final int id;
  final String name;

  const GeoItem({required this.id, required this.name});

  @override
  bool operator ==(Object other) => other is GeoItem && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// /api/geo proxy'si üzerinden il/ilçe/mahalle listelerini getirir.
/// Sonuçlar bellekte önbelleğe alınır (sunucu da 24 saat cache'ler).
class AddressService {
  AddressService(this._api);

  final ApiService _api;

  static List<GeoItem>? _provinces;
  static final Map<int, List<GeoItem>> _districts = {};
  static final Map<int, List<GeoItem>> _neighborhoods = {};

  List<GeoItem> _parse(Map<String, dynamic> response) {
    final raw = response['items'];
    if (raw is! List) return [];
    return [
      for (final it in raw)
        if (it is Map && it['id'] != null && it['name'] != null)
          GeoItem(id: (it['id'] as num).toInt(), name: it['name'].toString()),
    ];
  }

  Future<List<GeoItem>> provinces() async {
    if (_provinces != null) return _provinces!;
    _provinces = _parse(await _api.get(AppConstants.geoProvincesEndpoint));
    return _provinces!;
  }

  Future<List<GeoItem>> districts(int provinceId) async {
    final cached = _districts[provinceId];
    if (cached != null) return cached;
    final items = _parse(await _api
        .get('${AppConstants.geoDistrictsEndpoint}?province_id=$provinceId'));
    _districts[provinceId] = items;
    return items;
  }

  Future<List<GeoItem>> neighborhoods(int districtId) async {
    final cached = _neighborhoods[districtId];
    if (cached != null) return cached;
    final items = _parse(await _api.get(
        '${AppConstants.geoNeighborhoodsEndpoint}?district_id=$districtId'));
    _neighborhoods[districtId] = items;
    return items;
  }
}
