// App Store スクショ撮影用の共通ハーネス（integration_test から利用）。
// 内見物件をデモ投入してホーム一覧を撮影する。
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'models/property.dart';
import 'providers/uchimiru_provider.dart';
import 'screens/home_screen.dart';
import 'theme.dart';

class ShotFrame {
  final int index;
  final String name;
  const ShotFrame(this.index, this.name);
}

late UchimiruProvider _provider;

Future<void> shotSetup() async {
  _provider = UchimiruProvider();
  await _provider.load();
  if (_provider.properties.isEmpty) {
    final now = DateTime.now();
    Property p(String name,
            {int? rent,
            int? fee,
            String layout = '',
            double? area,
            String floor = '',
            String station = '',
            int? walk,
            int rating = 0}) =>
        Property(
          id: 'seed',
          name: name,
          rent: rent,
          managementFee: fee,
          layout: layout,
          area: area,
          floor: floor,
          station: station,
          walkMinutes: walk,
          rating: rating,
          createdAt: now,
        );
    await _provider.addProperty(p('グランメゾン恵比寿 302',
        rent: 138000,
        fee: 8000,
        layout: '1LDK',
        area: 40.2,
        floor: '3/8',
        station: '恵比寿',
        walk: 6,
        rating: 4));
    await _provider.addProperty(p('サンライズ中目黒 5F',
        rent: 122000,
        fee: 6000,
        layout: '1K',
        area: 28.5,
        floor: '5/6',
        station: '中目黒',
        walk: 9,
        rating: 3));
    await _provider.addProperty(p('パークサイド代官山 201',
        rent: 165000,
        fee: 10000,
        layout: '2DK',
        area: 48.0,
        floor: '2/4',
        station: '代官山',
        walk: 4,
        rating: 5));
  }
}

List<ShotFrame> shotFrames() => const [ShotFrame(0, '01_home')];

Widget shotApp(int index) => ChangeNotifierProvider<UchimiruProvider>.value(
      value: _provider,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('ja'),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ja'), Locale('en')],
        home: const HomeScreen(),
      ),
    );
