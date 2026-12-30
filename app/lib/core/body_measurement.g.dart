// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'body_measurement.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class BodyMeasurementAdapter extends TypeAdapter<BodyMeasurement> {
  @override
  final typeId = 1;

  @override
  BodyMeasurement read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return BodyMeasurement(
      part: fields[0] as BodyPart,
      value: (fields[1] as num).toDouble(),
      day: fields[2] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, BodyMeasurement obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.part)
      ..writeByte(1)
      ..write(obj.value)
      ..writeByte(2)
      ..write(obj.day);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BodyMeasurementAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class BodyPartAdapter extends TypeAdapter<BodyPart> {
  @override
  final typeId = 2;

  @override
  BodyPart read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return BodyPart.waist;
      case 1:
        return BodyPart.hips;
      case 2:
        return BodyPart.chest;
      case 3:
        return BodyPart.upperArm;
      case 4:
        return BodyPart.thigh;
      case 5:
        return BodyPart.bodyFat;
      default:
        return BodyPart.waist;
    }
  }

  @override
  void write(BinaryWriter writer, BodyPart obj) {
    switch (obj) {
      case BodyPart.waist:
        writer.writeByte(0);
      case BodyPart.hips:
        writer.writeByte(1);
      case BodyPart.chest:
        writer.writeByte(2);
      case BodyPart.upperArm:
        writer.writeByte(3);
      case BodyPart.thigh:
        writer.writeByte(4);
      case BodyPart.bodyFat:
        writer.writeByte(5);
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BodyPartAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
