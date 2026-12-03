// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'new_reservation_cubit.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$NewReservationState {

 List<CommonArea> get areas; int? get areaId; DateTime get date; int get fromHour; int get toHour; int get guests;/// Horas ocupadas del área en la fecha elegida (`/availability`).
 Set<int> get takenHours; bool get loadingAvailability; bool get acceptedRules; bool get submitting; String? get error; ReservationBlock? get created;/// Se incrementa cada vez que el backend rechaza la reserva por deuda (409 DEBT_PENDING):
/// la pantalla muestra el banner. [debtAmount] es el monto vencido informado.
 int get debtBlocks; double get debtAmount;
/// Create a copy of NewReservationState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NewReservationStateCopyWith<NewReservationState> get copyWith => _$NewReservationStateCopyWithImpl<NewReservationState>(this as NewReservationState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NewReservationState&&const DeepCollectionEquality().equals(other.areas, areas)&&(identical(other.areaId, areaId) || other.areaId == areaId)&&(identical(other.date, date) || other.date == date)&&(identical(other.fromHour, fromHour) || other.fromHour == fromHour)&&(identical(other.toHour, toHour) || other.toHour == toHour)&&(identical(other.guests, guests) || other.guests == guests)&&const DeepCollectionEquality().equals(other.takenHours, takenHours)&&(identical(other.loadingAvailability, loadingAvailability) || other.loadingAvailability == loadingAvailability)&&(identical(other.acceptedRules, acceptedRules) || other.acceptedRules == acceptedRules)&&(identical(other.submitting, submitting) || other.submitting == submitting)&&(identical(other.error, error) || other.error == error)&&(identical(other.created, created) || other.created == created)&&(identical(other.debtBlocks, debtBlocks) || other.debtBlocks == debtBlocks)&&(identical(other.debtAmount, debtAmount) || other.debtAmount == debtAmount));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(areas),areaId,date,fromHour,toHour,guests,const DeepCollectionEquality().hash(takenHours),loadingAvailability,acceptedRules,submitting,error,created,debtBlocks,debtAmount);

@override
String toString() {
  return 'NewReservationState(areas: $areas, areaId: $areaId, date: $date, fromHour: $fromHour, toHour: $toHour, guests: $guests, takenHours: $takenHours, loadingAvailability: $loadingAvailability, acceptedRules: $acceptedRules, submitting: $submitting, error: $error, created: $created, debtBlocks: $debtBlocks, debtAmount: $debtAmount)';
}


}

/// @nodoc
abstract mixin class $NewReservationStateCopyWith<$Res>  {
  factory $NewReservationStateCopyWith(NewReservationState value, $Res Function(NewReservationState) _then) = _$NewReservationStateCopyWithImpl;
@useResult
$Res call({
 List<CommonArea> areas, int? areaId, DateTime date, int fromHour, int toHour, int guests, Set<int> takenHours, bool loadingAvailability, bool acceptedRules, bool submitting, String? error, ReservationBlock? created, int debtBlocks, double debtAmount
});




}
/// @nodoc
class _$NewReservationStateCopyWithImpl<$Res>
    implements $NewReservationStateCopyWith<$Res> {
  _$NewReservationStateCopyWithImpl(this._self, this._then);

  final NewReservationState _self;
  final $Res Function(NewReservationState) _then;

/// Create a copy of NewReservationState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? areas = null,Object? areaId = freezed,Object? date = null,Object? fromHour = null,Object? toHour = null,Object? guests = null,Object? takenHours = null,Object? loadingAvailability = null,Object? acceptedRules = null,Object? submitting = null,Object? error = freezed,Object? created = freezed,Object? debtBlocks = null,Object? debtAmount = null,}) {
  return _then(_self.copyWith(
areas: null == areas ? _self.areas : areas // ignore: cast_nullable_to_non_nullable
as List<CommonArea>,areaId: freezed == areaId ? _self.areaId : areaId // ignore: cast_nullable_to_non_nullable
as int?,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,fromHour: null == fromHour ? _self.fromHour : fromHour // ignore: cast_nullable_to_non_nullable
as int,toHour: null == toHour ? _self.toHour : toHour // ignore: cast_nullable_to_non_nullable
as int,guests: null == guests ? _self.guests : guests // ignore: cast_nullable_to_non_nullable
as int,takenHours: null == takenHours ? _self.takenHours : takenHours // ignore: cast_nullable_to_non_nullable
as Set<int>,loadingAvailability: null == loadingAvailability ? _self.loadingAvailability : loadingAvailability // ignore: cast_nullable_to_non_nullable
as bool,acceptedRules: null == acceptedRules ? _self.acceptedRules : acceptedRules // ignore: cast_nullable_to_non_nullable
as bool,submitting: null == submitting ? _self.submitting : submitting // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,created: freezed == created ? _self.created : created // ignore: cast_nullable_to_non_nullable
as ReservationBlock?,debtBlocks: null == debtBlocks ? _self.debtBlocks : debtBlocks // ignore: cast_nullable_to_non_nullable
as int,debtAmount: null == debtAmount ? _self.debtAmount : debtAmount // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [NewReservationState].
extension NewReservationStatePatterns on NewReservationState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NewReservationState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NewReservationState() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NewReservationState value)  $default,){
final _that = this;
switch (_that) {
case _NewReservationState():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NewReservationState value)?  $default,){
final _that = this;
switch (_that) {
case _NewReservationState() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<CommonArea> areas,  int? areaId,  DateTime date,  int fromHour,  int toHour,  int guests,  Set<int> takenHours,  bool loadingAvailability,  bool acceptedRules,  bool submitting,  String? error,  ReservationBlock? created,  int debtBlocks,  double debtAmount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NewReservationState() when $default != null:
return $default(_that.areas,_that.areaId,_that.date,_that.fromHour,_that.toHour,_that.guests,_that.takenHours,_that.loadingAvailability,_that.acceptedRules,_that.submitting,_that.error,_that.created,_that.debtBlocks,_that.debtAmount);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<CommonArea> areas,  int? areaId,  DateTime date,  int fromHour,  int toHour,  int guests,  Set<int> takenHours,  bool loadingAvailability,  bool acceptedRules,  bool submitting,  String? error,  ReservationBlock? created,  int debtBlocks,  double debtAmount)  $default,) {final _that = this;
switch (_that) {
case _NewReservationState():
return $default(_that.areas,_that.areaId,_that.date,_that.fromHour,_that.toHour,_that.guests,_that.takenHours,_that.loadingAvailability,_that.acceptedRules,_that.submitting,_that.error,_that.created,_that.debtBlocks,_that.debtAmount);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<CommonArea> areas,  int? areaId,  DateTime date,  int fromHour,  int toHour,  int guests,  Set<int> takenHours,  bool loadingAvailability,  bool acceptedRules,  bool submitting,  String? error,  ReservationBlock? created,  int debtBlocks,  double debtAmount)?  $default,) {final _that = this;
switch (_that) {
case _NewReservationState() when $default != null:
return $default(_that.areas,_that.areaId,_that.date,_that.fromHour,_that.toHour,_that.guests,_that.takenHours,_that.loadingAvailability,_that.acceptedRules,_that.submitting,_that.error,_that.created,_that.debtBlocks,_that.debtAmount);case _:
  return null;

}
}

}

/// @nodoc


class _NewReservationState extends NewReservationState {
  const _NewReservationState({required final  List<CommonArea> areas, this.areaId, required this.date, this.fromHour = 10, this.toHour = 11, this.guests = 1, final  Set<int> takenHours = const <int>{}, this.loadingAvailability = false, this.acceptedRules = false, this.submitting = false, this.error, this.created, this.debtBlocks = 0, this.debtAmount = 0}): _areas = areas,_takenHours = takenHours,super._();
  

 final  List<CommonArea> _areas;
@override List<CommonArea> get areas {
  if (_areas is EqualUnmodifiableListView) return _areas;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_areas);
}

@override final  int? areaId;
@override final  DateTime date;
@override@JsonKey() final  int fromHour;
@override@JsonKey() final  int toHour;
@override@JsonKey() final  int guests;
/// Horas ocupadas del área en la fecha elegida (`/availability`).
 final  Set<int> _takenHours;
/// Horas ocupadas del área en la fecha elegida (`/availability`).
@override@JsonKey() Set<int> get takenHours {
  if (_takenHours is EqualUnmodifiableSetView) return _takenHours;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_takenHours);
}

@override@JsonKey() final  bool loadingAvailability;
@override@JsonKey() final  bool acceptedRules;
@override@JsonKey() final  bool submitting;
@override final  String? error;
@override final  ReservationBlock? created;
/// Se incrementa cada vez que el backend rechaza la reserva por deuda (409 DEBT_PENDING):
/// la pantalla muestra el banner. [debtAmount] es el monto vencido informado.
@override@JsonKey() final  int debtBlocks;
@override@JsonKey() final  double debtAmount;

/// Create a copy of NewReservationState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NewReservationStateCopyWith<_NewReservationState> get copyWith => __$NewReservationStateCopyWithImpl<_NewReservationState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _NewReservationState&&const DeepCollectionEquality().equals(other._areas, _areas)&&(identical(other.areaId, areaId) || other.areaId == areaId)&&(identical(other.date, date) || other.date == date)&&(identical(other.fromHour, fromHour) || other.fromHour == fromHour)&&(identical(other.toHour, toHour) || other.toHour == toHour)&&(identical(other.guests, guests) || other.guests == guests)&&const DeepCollectionEquality().equals(other._takenHours, _takenHours)&&(identical(other.loadingAvailability, loadingAvailability) || other.loadingAvailability == loadingAvailability)&&(identical(other.acceptedRules, acceptedRules) || other.acceptedRules == acceptedRules)&&(identical(other.submitting, submitting) || other.submitting == submitting)&&(identical(other.error, error) || other.error == error)&&(identical(other.created, created) || other.created == created)&&(identical(other.debtBlocks, debtBlocks) || other.debtBlocks == debtBlocks)&&(identical(other.debtAmount, debtAmount) || other.debtAmount == debtAmount));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_areas),areaId,date,fromHour,toHour,guests,const DeepCollectionEquality().hash(_takenHours),loadingAvailability,acceptedRules,submitting,error,created,debtBlocks,debtAmount);

@override
String toString() {
  return 'NewReservationState(areas: $areas, areaId: $areaId, date: $date, fromHour: $fromHour, toHour: $toHour, guests: $guests, takenHours: $takenHours, loadingAvailability: $loadingAvailability, acceptedRules: $acceptedRules, submitting: $submitting, error: $error, created: $created, debtBlocks: $debtBlocks, debtAmount: $debtAmount)';
}


}

/// @nodoc
abstract mixin class _$NewReservationStateCopyWith<$Res> implements $NewReservationStateCopyWith<$Res> {
  factory _$NewReservationStateCopyWith(_NewReservationState value, $Res Function(_NewReservationState) _then) = __$NewReservationStateCopyWithImpl;
@override @useResult
$Res call({
 List<CommonArea> areas, int? areaId, DateTime date, int fromHour, int toHour, int guests, Set<int> takenHours, bool loadingAvailability, bool acceptedRules, bool submitting, String? error, ReservationBlock? created, int debtBlocks, double debtAmount
});




}
/// @nodoc
class __$NewReservationStateCopyWithImpl<$Res>
    implements _$NewReservationStateCopyWith<$Res> {
  __$NewReservationStateCopyWithImpl(this._self, this._then);

  final _NewReservationState _self;
  final $Res Function(_NewReservationState) _then;

/// Create a copy of NewReservationState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? areas = null,Object? areaId = freezed,Object? date = null,Object? fromHour = null,Object? toHour = null,Object? guests = null,Object? takenHours = null,Object? loadingAvailability = null,Object? acceptedRules = null,Object? submitting = null,Object? error = freezed,Object? created = freezed,Object? debtBlocks = null,Object? debtAmount = null,}) {
  return _then(_NewReservationState(
areas: null == areas ? _self._areas : areas // ignore: cast_nullable_to_non_nullable
as List<CommonArea>,areaId: freezed == areaId ? _self.areaId : areaId // ignore: cast_nullable_to_non_nullable
as int?,date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as DateTime,fromHour: null == fromHour ? _self.fromHour : fromHour // ignore: cast_nullable_to_non_nullable
as int,toHour: null == toHour ? _self.toHour : toHour // ignore: cast_nullable_to_non_nullable
as int,guests: null == guests ? _self.guests : guests // ignore: cast_nullable_to_non_nullable
as int,takenHours: null == takenHours ? _self._takenHours : takenHours // ignore: cast_nullable_to_non_nullable
as Set<int>,loadingAvailability: null == loadingAvailability ? _self.loadingAvailability : loadingAvailability // ignore: cast_nullable_to_non_nullable
as bool,acceptedRules: null == acceptedRules ? _self.acceptedRules : acceptedRules // ignore: cast_nullable_to_non_nullable
as bool,submitting: null == submitting ? _self.submitting : submitting // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,created: freezed == created ? _self.created : created // ignore: cast_nullable_to_non_nullable
as ReservationBlock?,debtBlocks: null == debtBlocks ? _self.debtBlocks : debtBlocks // ignore: cast_nullable_to_non_nullable
as int,debtAmount: null == debtAmount ? _self.debtAmount : debtAmount // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

// dart format on
