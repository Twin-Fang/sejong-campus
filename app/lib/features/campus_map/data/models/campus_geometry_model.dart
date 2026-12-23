import '../../domain/entities/campus_geometry.dart';

/// tool/gen_campus_map.mjs가 만든 assets/campus_map.json.
CampusGeometry campusGeometryFromJson(Map<String, dynamic> json) => CampusGeometry(
  boundary: _points(json['boundary']),
  context: _lines(json['context']),
  green: _lines(json['green']),
  water: _lines(json['water']),
  field: _points(json['field']),
  roads: [for (final road in json['roads'] as List) (width: _number(road['width']), points: _points(road['points']))],
  lanes: _lines(json['lanes']),
  walks: _lines(json['walks']),
  steps: _lines(json['steps']),
  marks: [
    for (final mark in json['marks'] as List)
      (
        at: (_number(mark['x']), _number(mark['z'])),
        label: mark['label'] as String,
        kind: MarkKind.values.byName(mark['kind'] as String),
      ),
  ],
  buildings: [
    for (final building in json['buildings'] as List)
      CampusBuilding(
        name: building['name'] as String,
        number: building['no'] as int?,
        blocks: [
          for (final block in building['blocks'] as List)
            CampusBlock(
              footprint: _points(block['footprint']),
              from: _number(block['from']),
              to: _number(block['to']),
              roof: [
                for (final face in block['roof'] as List)
                  [for (final p in face as List) (_number(p[0]), _number(p[1]), _number(p[2]))],
              ],
            ),
        ],
      ),
  ],
);

double _number(Object? value) => (value as num).toDouble();

List<MapPoint> _points(Object? json) => [for (final p in json as List) (_number(p[0]), _number(p[1]))];

List<List<MapPoint>> _lines(Object? json) => [for (final line in json as List) _points(line)];
