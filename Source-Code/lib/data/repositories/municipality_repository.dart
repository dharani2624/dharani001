import 'dart:convert';
import 'package:flutter/services.dart';
import '../../models/office.dart';
import '../../models/procedure.dart';
import '../../models/reference_models.dart';
import '../../models/service_category.dart';

class MunicipalityData {
  final List<ServiceCategory> categories;
  final List<Procedure> procedures;
  final List<MunicipalOffice> offices;
  final ReferenceBundle reference;

  const MunicipalityData({
    required this.categories,
    required this.procedures,
    required this.offices,
    required this.reference,
  });
}

class MunicipalityRepository {
  const MunicipalityRepository();

  Future<MunicipalityData> loadAll() async {
    final results = await Future.wait([
      rootBundle.loadString('assets/data/categories.json'),
      rootBundle.loadString('assets/data/procedures.json'),
      rootBundle.loadString('assets/data/offices.json'),
      rootBundle.loadString('assets/data/reference.json'),
    ]);

    final categories = (jsonDecode(results[0]) as List<dynamic>)
        .map((e) => ServiceCategory.fromJson(e as Map<String, dynamic>))
        .toList();

    final procedures = (jsonDecode(results[1]) as List<dynamic>)
        .map((e) => Procedure.fromJson(e as Map<String, dynamic>))
        .toList();

    final offices = (jsonDecode(results[2]) as List<dynamic>)
        .map((e) => MunicipalOffice.fromJson(e as Map<String, dynamic>))
        .toList();

    final reference = ReferenceBundle.fromJson(
      jsonDecode(results[3]) as Map<String, dynamic>,
    );

    return MunicipalityData(
      categories: categories,
      procedures: procedures,
      offices: offices,
      reference: reference,
    );
  }
}
