/// Penghitung ringan untuk membuktikan optimasi secara kuantitatif.
///
/// Counter ini bukan pengganti DevTools; ia dipakai sebagai bukti pendukung
/// bahwa jumlah widget yang dibangun dan request jaringan memang berubah.
class PerfCounters {
  const PerfCounters._();

  static int homeBuilds = 0;
  static int tileBuilds = 0;
  static int imageWidgetBuilds = 0;
  static int cacheHits = 0;
  static int networkFetches = 0;
  static int detailBuilds = 0;

  static void reset() {
    homeBuilds = 0;
    tileBuilds = 0;
    imageWidgetBuilds = 0;
    cacheHits = 0;
    networkFetches = 0;
    detailBuilds = 0;
  }

  static void recordHomeBuild() => homeBuilds++;
  static void recordTileBuild() => tileBuilds++;
  static void recordImageBuild() => imageWidgetBuilds++;
  static void recordCacheHit() => cacheHits++;
  static void recordNetworkFetch() => networkFetches++;
  static void recordDetailBuild() => detailBuilds++;

  static Map<String, int> snapshot() => <String, int>{
    'home_builds': homeBuilds,
    'tile_builds': tileBuilds,
    'image_widget_builds': imageWidgetBuilds,
    'cache_hits': cacheHits,
    'network_fetches': networkFetches,
    'detail_builds': detailBuilds,
  };
}
