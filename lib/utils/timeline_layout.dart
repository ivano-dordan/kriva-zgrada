import 'package:ferit_raspored/models/lecture.dart';

/// A lecture plus where it goes when classes overlap in time.
class PlacedLecture {
  const PlacedLecture({
    required this.lecture,
    required this.column,
    required this.columnCount,
  });

  final Lecture lecture;
  final int column; // 0 = leftmost
  final int columnCount; // columns in its overlap cluster
}

/// Puts overlapping lectures side by side.
///
/// Lectures that overlap (directly or through each other) form a cluster.
/// Inside a cluster each lecture takes the first column that's free at its
/// start time, and all of them share the cluster's width equally.
List<PlacedLecture> layoutColumns(List<Lecture> lectures) {
  final sorted = [...lectures]..sort((a, b) => a.start.compareTo(b.start));
  final result = <PlacedLecture>[];

  var cluster = <(Lecture, int)>[]; // lecture + its column
  var columnEnds = <DateTime>[]; // when each column becomes free
  DateTime? clusterEnd;

  void closeCluster() {
    for (final (lecture, column) in cluster) {
      result.add(
        PlacedLecture(
          lecture: lecture,
          column: column,
          columnCount: columnEnds.length,
        ),
      );
    }
    cluster = [];
    columnEnds = [];
    clusterEnd = null;
  }

  for (final lecture in sorted) {
    // Starts after everything in the cluster has ended -> new cluster.
    if (clusterEnd != null && !lecture.start.isBefore(clusterEnd!)) {
      closeCluster();
    }

    var column = columnEnds.indexWhere((end) => !lecture.start.isBefore(end));
    if (column == -1) {
      column = columnEnds.length;
      columnEnds.add(lecture.end);
    } else {
      columnEnds[column] = lecture.end;
    }
    cluster.add((lecture, column));

    if (clusterEnd == null || lecture.end.isAfter(clusterEnd!)) {
      clusterEnd = lecture.end;
    }
  }
  closeCluster();

  return result;
}
