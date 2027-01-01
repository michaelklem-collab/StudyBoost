// NOT Unreal. A hand-written outline of the parts of its API this project uses, so the Unreal layer can be type-checked
// on machines that don't have the engine. It catches typos, missing methods, wrong signatures and shadowed names.
// It cannot prove the project builds in Unreal: these declarations come from memory, not from Epic's headers. Where
// Unreal's own overloads are picky about mixing number types, this is pickier.
#pragma once
#include <cmath>
#include <cstdint>
#include <cstddef>
#include <functional>
#include <initializer_list>
#include <tuple>
#include <type_traits>
#include <utility>

using uint8 = uint8_t; using int8 = int8_t; using uint16 = uint16_t; using int16 = int16_t; using int32 = int32_t; using uint32 = uint32_t;
using int64 = long long; using uint64 = unsigned long long; using TCHAR = char16_t; using SIZE_T = size_t;
#define TEXT(x) u##x
#define UE_PI (3.1415926535897932f)
#define UE_ARRAY_COUNT(a) (sizeof(a) / sizeof((a)[0]))
#define UTF8_TO_TCHAR(s) (FakeConvert(s))
#define TCHAR_TO_UTF8(s) (FakeBack(s))
const TCHAR* FakeConvert(const char*);
const char* FakeBack(const TCHAR*);
#define LIKELY(x) (x)
#define ESPMode_ThreadSafe
#define INDEX_NONE (-1)
template <class T> constexpr std::remove_reference_t<T>&& MoveTemp(T&& V) { static_assert(!std::is_const_v<std::remove_reference_t<T>>); return static_cast<std::remove_reference_t<T>&&>(V); }

// Text ---------------------------------------------------------------------------------------------------------------
template <class T> class TArray;
struct FString
{
	FString(); FString(const TCHAR*);
	const TCHAR* operator*() const;
	int32 Len() const; bool IsEmpty() const; void Reset(int32 = 0); void Empty();
	FString TrimStartAndEnd() const; bool Contains(const FString&) const; bool Contains(const TCHAR*) const;
	int32 ParseIntoArray(TArray<FString>&, const TCHAR*, bool = true) const; int32 ParseIntoArrayLines(TArray<FString>&, bool = true) const;
	FString& operator+=(const FString&); FString& operator+=(const TCHAR*);
	const TCHAR* begin() const; const TCHAR* end() const;
	static FString Chr(TCHAR); static FString FromInt(int32);
	template <class F, class... A> static FString Printf(const F&, A...) { static_assert((... && (std::is_arithmetic_v<A> || std::is_pointer_v<A> || std::is_enum_v<A>)), "Printf arguments must be plain values: did you forget the * on an FString?"); return {}; }
};
FString operator+(const FString&, const FString&); FString operator+(const FString&, const TCHAR*); FString operator+(const TCHAR*, const FString&);
FString operator/(const FString&, const FString&); FString operator/(const FString&, const TCHAR*);
bool operator==(const FString&, const FString&); bool operator==(const FString&, const TCHAR*); bool operator!=(const FString&, const FString&);
struct FChar { static bool IsAlnum(TCHAR); };
enum EName { NAME_None };
struct FName
{
	FName(); FName(EName); FName(const TCHAR*); FName(const char*); explicit FName(const FString&);
	FString ToString() const; bool IsNone() const; bool operator==(const FName&) const; bool operator==(const TCHAR*) const;
};
struct FNumberFormattingOptions;
struct FText
{
	static const FText& GetEmpty(); static FText FromString(const FString&); static FText FromString(FString&&); static FText AsNumber(int32);
	template <class... A> static FText Format(const FText&, A...) { static_assert((... && (std::is_arithmetic_v<A> || std::is_same_v<A, FText>)), "FText::Format takes numbers and FText"); return {}; }
	bool IsEmpty() const; const FString& ToString() const;
};
FText FakeLoc();
#define NSLOCTEXT(a, b, c) FakeLoc()
#define LOCTEXT(b, c) FakeLoc2(LOCTEXT_NAMESPACE, c)
FText FakeLoc2(const char*, const char*);

// Containers ---------------------------------------------------------------------------------------------------------
template <class T> struct TArrayView { const T& operator[](int32) const; int32 Num() const; template <class U> bool Contains(const U&) const; };
template <class T, int N> TArrayView<const T> MakeArrayView(T (&)[N]);
template <class T> TArrayView<const T> MakeArrayView(const T*, int32);
template <class T> class TArray
{
public:
	TArray(); TArray(std::initializer_list<T>);
	int32 Add(const T&); int32 Add(T&&); T& AddDefaulted_GetRef(); T& operator[](int32); const T& operator[](int32) const;
	int32 Num() const; bool IsValidIndex(int32) const; void Reset(int32 = 0); void Empty(); void SetNum(int32); void Init(const T&, int32); void Reserve(int32);
	void RemoveAt(int32); int32 Remove(const T&); template <class P> int32 RemoveAll(P Pred) { return static_cast<int32>(Pred(*GetData())); }
	template <class U> bool Contains(const U& V) const { return static_cast<bool>(*GetData() == V); }
	template <class P> bool ContainsByPredicate(P Pred) const { return static_cast<bool>(Pred(*GetData())); }
	template <class P> const T* FindByPredicate(P Pred) const { return Pred(*GetData()) ? GetData() : nullptr; }
	T& Last(); const T& Last() const; T* GetData(); const T* GetData() const; T* begin(); T* end(); const T* begin() const; const T* end() const;
};
template <class K, class V> struct TPair { K Key; V Value; };
template <class K, class V> struct TMap
{
	TMap(); TMap(std::initializer_list<TPair<K, V>>);
	V& Add(const K&, const V&); V& Add(const K&); V* Find(const K&); const V* Find(const K&) const; V FindRef(const K&) const; V& FindChecked(const K&); V& operator[](const K&); void Reset(); int32 Num() const;
};
template <class T> struct TOptional { TOptional(); TOptional(const T&); bool IsSet() const; const T& GetValue() const; void Reset(); };
template <class F> using TFunction = std::function<F>;
template <class F> struct TFunctionRef; template <class R, class... A> struct TFunctionRef<R(A...)> { template <class F> TFunctionRef(F&&) { static_assert(std::is_invocable_r_v<R, F, A...>); } R operator()(A...) const; };
enum class ESPMode { NotThreadSafe, ThreadSafe };
template <class T, ESPMode M = ESPMode::ThreadSafe> struct TSharedPtr;
template <class T, ESPMode M = ESPMode::ThreadSafe> struct TSharedRef
{
	template <class U, class = std::enable_if_t<std::is_convertible_v<U*, T*>>> TSharedRef(const TSharedRef<U, M>&);
	TSharedRef(const TSharedRef&); TSharedRef& operator=(const TSharedRef&); T* operator->() const; T& operator*() const; T& Get() const;
};
template <class T, ESPMode M> struct TSharedPtr
{
	TSharedPtr(); TSharedPtr(std::nullptr_t);
	template <class U, class = std::enable_if_t<std::is_convertible_v<U*, T*>>> TSharedPtr(const TSharedPtr<U, M>&);
	template <class U, class = std::enable_if_t<std::is_convertible_v<U*, T*>>> TSharedPtr(const TSharedRef<U, M>&);
	T* operator->() const; T& operator*() const; T* Get() const; bool IsValid() const; void Reset(); TSharedRef<T, M> ToSharedRef() const; explicit operator bool() const;
};
template <class T, ESPMode M = ESPMode::ThreadSafe, class... A> TSharedRef<T, M> MakeShared(A&&... Args) { using Check = decltype(T(std::forward<A>(Args)...)); return *static_cast<TSharedRef<T, M>*>(nullptr); }

// Maths --------------------------------------------------------------------------------------------------------------
template <class T> struct TVec2 { T X, Y; TVec2(); TVec2(T, T); };
using FVector2D = TVec2<double>; using FVector2f = TVec2<float>;
struct FRotator; struct FQuat;
template <class T> struct TVec
{
	T X, Y, Z;
	TVec(); explicit TVec(T); TVec(T, T, T); template <class U> explicit TVec(const TVec<U>&);
	static const TVec ZeroVector, UpVector, RightVector, ForwardVector;
	TVec operator+(const TVec&) const; TVec operator-(const TVec&) const; TVec operator-() const; TVec& operator+=(const TVec&); TVec& operator-=(const TVec&);
	template <class U, class = std::enable_if_t<std::is_arithmetic_v<U>>> TVec operator*(U) const; template <class U, class = std::enable_if_t<std::is_arithmetic_v<U>>> TVec operator/(U) const;
	T Size() const; T Size2D() const; T SizeSquared() const; TVec GetSafeNormal() const; TVec GetSafeNormal2D() const; TVec GetClampedToMaxSize(T) const; TVec GetClampedToMaxSize2D(T) const; bool Equals(const TVec&, T = 1e-4) const; T GetMin() const;
	static T DotProduct(const TVec&, const TVec&); static TVec CrossProduct(const TVec&, const TVec&); static T Dist(const TVec&, const TVec&); static T DistSquared(const TVec&, const TVec&);
	FRotator Rotation() const;
};
using FVector = TVec<double>; using FVector3f = TVec<float>;
struct FVector4 { FVector4(double, double, double, double); };
struct FVector_NetQuantize : FVector { FVector_NetQuantize(); FVector_NetQuantize(const FVector&); };
struct FVector_NetQuantize10 : FVector { FVector_NetQuantize10(); FVector_NetQuantize10(const FVector&); };
struct FVector_NetQuantizeNormal : FVector { FVector_NetQuantizeNormal(); FVector_NetQuantizeNormal(const FVector&); };
struct FRotator { double Pitch, Yaw, Roll; FRotator(); FRotator(double, double, double); explicit FRotator(const FQuat&); FVector Vector() const; FQuat Quaternion() const; FVector RotateVector(const FVector&) const; static double NormalizeAxis(double); static const FRotator ZeroRotator; };
struct FQuat { FQuat(); FQuat(const FVector&, double); explicit FQuat(const FRotator&); static const FQuat Identity; FQuat operator*(const FQuat&) const; FVector operator*(const FVector&) const; FQuat Inverse() const; void Normalize(double = 1e-8); void EnforceShortestArcWith(const FQuat&); void ToAxisAndAngle(FVector&, double&) const; FRotator Rotator() const; FVector GetRightVector() const; FVector RotateVector(const FVector&) const; };
struct FTransform { FTransform(); explicit FTransform(const FVector&); explicit FTransform(const FRotator&); FTransform(const FRotator&, const FVector&, const FVector& = FVector(1, 1, 1)); static const FTransform Identity; FVector TransformPosition(const FVector&) const; FVector InverseTransformPosition(const FVector&) const; FVector TransformPositionNoScale(const FVector&) const; FVector InverseTransformPositionNoScale(const FVector&) const; FRotator Rotator() const; };
namespace EAxis { enum Type { X, Y, Z }; }
struct FMatrix { FRotator Rotator() const; FVector GetUnitAxis(EAxis::Type) const; }; struct FRotationMatrix : FMatrix { FRotationMatrix(const FRotator&); static FMatrix MakeFromZ(const FVector&); };
struct FBoxSphereBounds { FVector BoxExtent; }; struct FBox { FBox ExpandBy(double) const; bool IsInside(const FVector&) const; };
struct FColor { uint8 R, G, B, A; FColor(uint8, uint8, uint8, uint8 = 255); FString ToHex() const; };
struct FLinearColor { float R, G, B, A; FLinearColor(); constexpr FLinearColor(float r, float g, float b, float a = 1) : R(r), G(g), B(b), A(a) {} FLinearColor(const FColor&); static FLinearColor FromSRGBColor(const FColor&); FLinearColor operator*(float) const; FColor ToFColor(bool) const; static const FLinearColor White; };
template <class T> concept AFloat = std::is_floating_point_v<T>;
struct FMath
{
	template <class T> static T Min(T, T); template <AFloat A, AFloat B> static double Min(A, B); template <class T> static T Max(T, T); template <AFloat A, AFloat B> static double Max(A, B);
	template <class T> static T Clamp(T, T, T); template <class T> static T Abs(T); template <class T> static T Square(T); template <AFloat T> static T Sqrt(T); template <AFloat T> static T Sin(T); template <AFloat T> static T Cos(T); template <AFloat T> static T Loge(T);
	static float FRand(); template <AFloat T> static T FRandRange(T, T); static int32 RandHelper(int32); static int32 Rand(); static FVector VRand(); template <AFloat T> static T Pow(T, T); template <AFloat T> static T Fmod(T, T); template <AFloat T> static T DegreesToRadians(T);
	template <class T, AFloat U> static T Lerp(const T&, const T&, U); template <AFloat T> static T FInterpTo(T, T, float, float); static FVector VInterpTo(const FVector&, const FVector&, float, float); static FRotator RInterpTo(const FRotator&, const FRotator&, float, float); template <AFloat T> static T InterpEaseOut(const T&, const T&, float, float);
	template <class T> static T GetMappedRangeValueClamped(const TVec2<T>&, const TVec2<T>&, T); static int32 CeilToInt32(float);
};

// Objects ------------------------------------------------------------------------------------------------------------
struct UClass; struct UWorld; struct AActor;
struct UObject { static UClass* StaticClass(); virtual ~UObject(); UWorld* GetWorld() const; UObject* GetOuter() const; template <class T> bool IsA() const; template <class T> bool Implements() const; template <class T> T* CreateDefaultSubobject(FName); virtual void PostInitializeComponents() {} FString GetName() const; };
struct UClass : UObject {}; struct UScriptStruct;
struct UInterface : UObject {};
template <class T> struct TObjectPtr
{
	T* P = nullptr; TObjectPtr() = default; TObjectPtr(std::nullptr_t) {} template <class U, class = std::enable_if_t<std::is_convertible_v<U*, T*>>> TObjectPtr(U* V) : P(V) {} template <class U, class = std::enable_if_t<std::is_convertible_v<U*, T*>>> TObjectPtr(const TObjectPtr<U>& V) : P(V.P) {}
	operator T*() const { return P; } T* operator->() const { return P; } T* Get() const { return P; }
};
template <class T> struct TWeakObjectPtr { TWeakObjectPtr(); TWeakObjectPtr(T*); template <class U, class = std::enable_if_t<std::is_convertible_v<U*, T*>>> TWeakObjectPtr(const TObjectPtr<U>&); T* Get() const; bool IsValid() const; T* operator->() const; bool operator==(const T*) const; };
template <class T> struct TSubclassOf { TSubclassOf(); TSubclassOf(UClass*); };
template <class To, class From> auto Cast(From* P) -> std::conditional_t<std::is_const_v<From>, const To*, To*>; template <class To, class From> To* Cast(const TObjectPtr<From>&); template <class To, class From> To* CastChecked(From*); template <class To, class From> To* CastChecked(const TObjectPtr<From>&);
enum EObjectFlags { RF_NoFlags, RF_Transient };
template <class T> T* NewObject(UObject*, UClass* = nullptr, FName = NAME_None, EObjectFlags = RF_NoFlags); template <class T> T* NewObject(UObject*, FName, EObjectFlags = RF_NoFlags); template <class T> T* LoadObject(UObject*, const TCHAR*);
bool IsValid(const UObject*);
#define UCLASS(...)
#define USTRUCT(...)
#define UENUM(...)
#define UPROPERTY(...)
#define UFUNCTION(...)
#define UINTERFACE(...)
#define FAKE_JOIN2(A, B, C, D) A##B##C##D
#define FAKE_JOIN(A, B, C, D) FAKE_JOIN2(A, B, C, D)
#define GENERATED_BODY(...) FAKE_JOIN(CURRENT_FILE_ID, _, __LINE__, _BODY)
struct FLifetimeProperty; enum ELifetimeCondition { COND_None, COND_SkipOwner };
#define DOREPLIFETIME(c, v) (void)OutLifetimeProps, (void)sizeof(std::declval<c>().v)
#define DOREPLIFETIME_CONDITION(c, v, k) (void)OutLifetimeProps, (void)k, (void)sizeof(std::declval<c>().v)
enum ELogVerbosity { Log, Warning, Error }; struct FLogCategory {}; template <class... A> void FakeLog(FLogCategory&, ELogVerbosity, const TCHAR*, A...);
#define DECLARE_LOG_CATEGORY_EXTERN(N, D, C) extern FLogCategory N
#define DEFINE_LOG_CATEGORY(N) FLogCategory N
#define UE_LOG(N, V, F, ...) FakeLog(N, V, F __VA_OPT__(,) __VA_ARGS__)
struct FDefaultGameModuleImpl {};
#define IMPLEMENT_PRIMARY_GAME_MODULE(A, B, C) A FakeModule_##B
struct FOutputDevice {}; extern FOutputDevice* GLog;
struct FDateTime { static FDateTime UtcNow(); int64 GetTicks() const; };
struct FPaths { static FString ProjectContentDir(); }; struct FFileHelper { static bool LoadFileToArray(TArray<uint8>&, const TCHAR*, uint32 = 0); }; struct FPackageName { static bool DoesPackageExist(const FString&); };
template <class... A> struct TDyn { template <class U, class C> void AddDynamic(U*, void (C::*)(A...)) { static_assert(std::is_base_of_v<C, U>); } };
template <class... A> struct TMulti { template <class U, class C> void AddUObject(U*, void (C::*)(A...)) {} };
template <class S> struct TDelegate; template <class R, class... A> struct TDelegate<R(A...)> { template <class F> static TDelegate CreateLambda(F Fn) { static_assert(std::is_invocable_r_v<R, F, A...>); return {}; } template <class U, class C> static TDelegate CreateSP(U*, R (C::*)(A...)) { return {}; } bool ExecuteIfBound(A...) const; };
using FSimpleDelegate = TDelegate<void()>;

// Input
struct FKey { FKey(); FText GetDisplayName(bool = true) const; bool IsValid() const; bool operator==(const FKey&) const; };
struct EKeys { static const FKey W, A, S, D, E, F, R, G, V, P, SpaceBar, LeftMouseButton, RightMouseButton, Escape, Mouse2D, MouseWheelAxis, Gamepad_Left2D, Gamepad_Right2D, Gamepad_FaceButton_Bottom, Gamepad_FaceButton_Left, Gamepad_FaceButton_Top, Gamepad_FaceButton_Right, Gamepad_RightTrigger, Gamepad_LeftTrigger, Gamepad_LeftShoulder, Gamepad_DPad_Up, Gamepad_RightThumbstick, Gamepad_Special_Right; };
struct FInputChord { FKey Key; FInputChord(); FInputChord(const FKey&); };
enum class EInputActionValueType : uint8 { Boolean, Axis1D, Axis2D, Axis3D }; enum class ETriggerEvent : uint8 { None, Triggered, Started, Ongoing, Canceled, Completed };
struct FInputActionValue { template <class T> T Get() const; }; struct UInputAction : UObject { EInputActionValueType ValueType; }; struct UInputModifier : UObject {};
struct UInputModifierSwizzleAxis : UInputModifier {}; struct UInputModifierNegate : UInputModifier {}; struct UInputModifierDeadZone : UInputModifier {}; struct UInputModifierScalar : UInputModifier { FVector Scalar; }; struct UInputModifierScaleByDeltaTime : UInputModifier {};
struct FEnhancedActionKeyMapping { TArray<TObjectPtr<UInputModifier>> Modifiers; }; struct UInputMappingContext : UObject { FEnhancedActionKeyMapping& MapKey(const UInputAction*, FKey); void UnmapAll(); };

// Physics
namespace ECollisionEnabled { enum Type { NoCollision, QueryOnly, PhysicsOnly, QueryAndPhysics }; }
enum ECollisionChannel { ECC_WorldStatic, ECC_WorldDynamic, ECC_Pawn, ECC_Visibility, ECC_Camera, ECC_PhysicsBody }; enum ECollisionResponse { ECR_Ignore, ECR_Overlap, ECR_Block }; enum ECanBeCharacterBase { ECB_No, ECB_Yes, ECB_Owner };
enum class ETeleportType : uint8 { None, TeleportPhysics }; enum class EPhysicsReplicationMode : uint8 { Default, PredictiveInterpolation, Resimulation };
struct FHitResult { FVector ImpactPoint; AActor* GetActor() const; }; struct FCollisionShape { static FCollisionShape MakeSphere(float); };
#define SCENE_QUERY_STAT(N) FName(TEXT(#N))
struct FCollisionQueryParams { FCollisionQueryParams(FName, bool = false, const AActor* = nullptr); void AddIgnoredActor(const AActor*); }; struct FCollisionObjectQueryParams { FCollisionObjectQueryParams(ECollisionChannel); void AddObjectTypesToQuery(ECollisionChannel); };
struct UPhysicalMaterial : UObject { float Friction, Restitution; }; struct FBodyInstance { uint8 bUseCCD : 1, bLockZTranslation : 1, bLockXRotation : 1, bLockYRotation : 1; };

// Components
namespace EComponentMobility { enum Type { Static, Stationary, Movable }; } enum ELevelTick { LEVELTICK_All }; enum ETickingGroup { TG_PrePhysics }; struct FActorComponentTickFunction { uint8 bCanEverTick : 1; ETickingGroup TickGroup; };
struct FAttachmentTransformRules { static const FAttachmentTransformRules KeepRelativeTransform; }; namespace EAttachLocation { enum Type { KeepRelativeOffset }; }
struct UActorComponent : UObject { FActorComponentTickFunction PrimaryComponentTick; AActor* GetOwner() const; void RegisterComponent(); void DestroyComponent(bool = false); void SetActive(bool, bool = false); void SetAutoActivate(bool); void SetCanEverAffectNavigation(bool); virtual void TickComponent(float, ELevelTick, FActorComponentTickFunction*); };
struct USceneComponent : UActorComponent
{
	void SetupAttachment(USceneComponent*, FName = NAME_None); bool AttachToComponent(USceneComponent*, const FAttachmentTransformRules&, FName = NAME_None); void SetRelativeLocation(const FVector&); void SetRelativeRotation(const FRotator&); void SetRelativeScale3D(const FVector&); void SetRelativeLocationAndRotation(const FVector&, const FRotator&);
	FVector GetRelativeLocation() const; FRotator GetRelativeRotation() const; FVector GetComponentLocation() const; const FTransform& GetComponentTransform() const; void SetWorldLocationAndRotation(const FVector&, const FRotator&); void SetWorldScale3D(const FVector&); void SetVisibility(bool, bool = false); bool IsVisible() const; void SetHiddenInGame(bool, bool = false); void SetMobility(EComponentMobility::Type); FVector ComponentVelocity; FBoxSphereBounds Bounds;
};
struct UPrimitiveComponent : USceneComponent
{
	FBodyInstance BodyInstance; TDyn<UPrimitiveComponent*, AActor*, UPrimitiveComponent*, FVector, const FHitResult&> OnComponentHit; TDyn<UPrimitiveComponent*, AActor*, UPrimitiveComponent*, int32, bool, const FHitResult&> OnComponentBeginOverlap; TDyn<UPrimitiveComponent*, AActor*, UPrimitiveComponent*, int32> OnComponentEndOverlap; ECanBeCharacterBase CanCharacterStepUpOn;
	void SetCollisionEnabled(ECollisionEnabled::Type); void SetCollisionObjectType(ECollisionChannel); void SetCollisionResponseToAllChannels(ECollisionResponse); void SetCollisionResponseToChannel(ECollisionChannel, ECollisionResponse); void SetGenerateOverlapEvents(bool); void SetSimulatePhysics(bool); bool IsSimulatingPhysics(FName = NAME_None) const; void SetNotifyRigidBodyCollision(bool); void SetEnableGravity(bool); bool IsGravityEnabled() const; void SetLinearDamping(float); void SetAngularDamping(float); void SetPhysMaterialOverride(UPhysicalMaterial*); void SetMassOverrideInKg(FName, float, bool = true); float GetMass() const;
	void WakeAllRigidBodies(); void AddImpulse(FVector, FName = NAME_None, bool = false); void AddImpulseAtLocation(FVector, FVector, FName = NAME_None); void AddAngularImpulseInRadians(FVector, FName = NAME_None, bool = false); FVector GetPhysicsLinearVelocity(FName = NAME_None); FVector GetPhysicsLinearVelocityAtPoint(FVector, FName = NAME_None); FVector GetPhysicsAngularVelocityInRadians(FName = NAME_None) const; void SetPhysicsLinearVelocity(FVector, bool = false, FName = NAME_None); void SetPhysicsAngularVelocityInRadians(FVector, bool = false, FName = NAME_None); void SetPhysicsAngularVelocityInDegrees(FVector, bool = false, FName = NAME_None);
	void SetCastShadow(bool); void SetOnlyOwnerSee(bool); void GetOverlappingActors(TArray<AActor*>&, TSubclassOf<AActor> = {}) const;
};
struct UShapeComponent : UPrimitiveComponent {}; struct UBoxComponent : UShapeComponent { static UClass* StaticClass(); void SetBoxExtent(FVector, bool = true); }; struct USphereComponent : UShapeComponent { void SetSphereRadius(float, bool = true); void InitSphereRadius(float); }; struct UCapsuleComponent : UShapeComponent { void InitCapsuleSize(float, float); void SetCapsuleSize(float, float, bool = true); };
struct UMaterialInterface : UObject {}; struct UMaterialInstanceDynamic : UMaterialInterface { static UMaterialInstanceDynamic* Create(UMaterialInterface*, UObject*); void SetVectorParameterValue(FName, FLinearColor); void SetScalarParameterValue(FName, float); };
struct FStaticMaterial { FName MaterialSlotName; FStaticMaterial(UMaterialInterface*, FName, FName); }; struct FMeshDescription;
struct UStaticMesh : UObject { struct FBuildMeshDescriptionsParams { bool bFastBuild, bBuildSimpleCollision, bMarkPackageDirty, bCommitMeshDescription; }; uint8 NeverStream : 1; void SetStaticMaterials(const TArray<FStaticMaterial>&); const TArray<FStaticMaterial>& GetStaticMaterials() const; bool BuildFromMeshDescriptions(const TArray<const FMeshDescription*>&, const FBuildMeshDescriptionsParams&); };
struct UStaticMeshComponent : UPrimitiveComponent { bool SetStaticMesh(UStaticMesh*); void SetMaterial(int32, UMaterialInterface*); };
struct FVertexID {}; struct FVertexInstanceID {}; struct FPolygonGroupID {}; struct FTriangleID {};
struct FMeshDescription { void ReserveNewVertices(int32); void ReserveNewVertexInstances(int32); void ReserveNewTriangles(int32); void ReserveNewPolygonGroups(int32); FPolygonGroupID CreatePolygonGroup(); FVertexID CreateVertex(); FVertexInstanceID CreateVertexInstance(FVertexID); FTriangleID CreateTriangle(FPolygonGroupID, TArrayView<const FVertexInstanceID>); };
template <class Id, class T> struct TFakeAttr { T& operator[](Id) const; void Set(Id, int32, const T&) const; void SetNumChannels(int32) const; }; template <class T> using TVertexAttributesRef = TFakeAttr<FVertexID, T>; template <class T> using TVertexInstanceAttributesRef = TFakeAttr<FVertexInstanceID, T>; template <class T> using TPolygonGroupAttributesRef = TFakeAttr<FPolygonGroupID, T>;
struct FStaticMeshAttributes { FStaticMeshAttributes(FMeshDescription&); void Register(); TVertexAttributesRef<FVector3f> GetVertexPositions(); TVertexInstanceAttributesRef<FVector3f> GetVertexInstanceNormals(); TVertexInstanceAttributesRef<FVector3f> GetVertexInstanceTangents(); TVertexInstanceAttributesRef<float> GetVertexInstanceBinormalSigns(); TVertexInstanceAttributesRef<FVector2f> GetVertexInstanceUVs(); TPolygonGroupAttributesRef<FName> GetPolygonGroupMaterialSlotNames(); };
enum EHorizTextAligment { EHTA_Left, EHTA_Center }; enum EVerticalTextAligment { EVRTA_TextTop, EVRTA_TextCenter };
struct UTextRenderComponent : UPrimitiveComponent { void SetText(const FText&); void SetHorizontalAlignment(EHorizTextAligment); void SetVerticalAlignment(EVerticalTextAligment); void SetWorldSize(float); void SetTextRenderColor(FColor); };
struct ULightComponent : USceneComponent { void SetIntensity(float); void SetLightColor(FLinearColor, bool = true); void SetCastShadows(bool); }; struct UDirectionalLightComponent : ULightComponent { uint8 bAtmosphereSunLight : 1; }; struct USkyLightComponent : USceneComponent { uint8 bRealTimeCapture : 1; void SetIntensity(float); }; struct USkyAtmosphereComponent : USceneComponent {};
enum class ELightUnits : uint8 { Unitless, Candelas, Lumens }; struct UPointLightComponent : ULightComponent { ELightUnits IntensityUnits; void SetAttenuationRadius(float); void SetSourceRadius(float); };
struct FPostProcessSettings { uint8 bOverride_AutoExposureSpeedDown : 1, bOverride_BloomIntensity : 1, bOverride_VignetteIntensity : 1, bOverride_ColorSaturation : 1, bOverride_ColorContrast : 1, bOverride_AmbientOcclusionIntensity : 1; float AutoExposureSpeedDown, BloomIntensity, VignetteIntensity, AmbientOcclusionIntensity; FVector4 ColorSaturation, ColorContrast; }; struct UPostProcessComponent : USceneComponent { FPostProcessSettings Settings; uint8 bUnbound : 1; };
struct UCameraComponent : USceneComponent { uint8 bUsePawnControlRotation : 1; void SetFieldOfView(float); void SetConstraintAspectRatio(bool); }; struct USpringArmComponent : USceneComponent { float TargetArmLength; FVector SocketOffset; uint8 bUsePawnControlRotation : 1; };
constexpr float INDEFINITELY_LOOPING_DURATION = 10000.0f; enum ESoundGroup { SOUNDGROUP_Default }; struct USoundBase : UObject { float Duration; }; struct USoundWave : USoundBase { int32 NumChannels; uint8 bLooping : 1; ESoundGroup SoundGroup; void SetSampleRate(uint32, bool = false); }; struct USoundWaveProcedural : USoundWave { virtual int32 GeneratePCMData(uint8*, const int32); };
struct FSoundAttenuationSettings { uint8 bAttenuate : 1, bSpatialize : 1; FVector AttenuationShapeExtents; float FalloffDistance; }; struct USoundAttenuation : UObject { FSoundAttenuationSettings Attenuation; }; struct UAudioComponent : USceneComponent { void Stop(); void StopDelayed(float); void SetVolumeMultiplier(float); void SetPitchMultiplier(float); };
struct UInputComponent : UActorComponent {}; struct UEnhancedInputComponent : UInputComponent { template <class U, class C> requires std::is_base_of_v<C, U> void BindAction(const UInputAction*, ETriggerEvent, U*, void (C::*)()); template <class U, class C> requires std::is_base_of_v<C, U> void BindAction(const UInputAction*, ETriggerEvent, U*, void (C::*)(const FInputActionValue&)); };

// Actors
enum ENetMode { NM_Standalone, NM_DedicatedServer, NM_ListenServer, NM_Client }; namespace EEndPlayReason { enum Type { Destroyed }; }
enum class ESpawnActorCollisionHandlingMethod : uint8 { Undefined, AlwaysSpawn }; struct FActorSpawnParameters { ESpawnActorCollisionHandlingMethod SpawnCollisionHandlingOverride; AActor* Owner; }; struct UGameInstance;
struct APawn; struct AController;
struct AActor : UObject
{
	static UClass* StaticClass(); FActorComponentTickFunction PrimaryActorTick; uint8 bReplicates : 1, bAlwaysRelevant : 1; float InitialLifeSpan; TObjectPtr<UInputComponent> InputComponent;
	virtual void BeginPlay(); virtual void Tick(float); virtual void EndPlay(const EEndPlayReason::Type); virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>&) const; bool SetRootComponent(USceneComponent*); USceneComponent* GetRootComponent() const; bool HasAuthority() const; ENetMode GetNetMode() const; bool Destroy(bool = false, bool = true); void SetLifeSpan(float); void ForceNetUpdate(); bool IsActorBeingDestroyed() const; bool HasActorBegunPlay() const; bool IsActorBeginningPlay() const;
	FVector GetActorLocation() const; FRotator GetActorRotation() const; FQuat GetActorQuat() const; FVector GetActorForwardVector() const; FVector GetActorUpVector() const; const FTransform& GetActorTransform() const; bool SetActorLocation(const FVector&, bool = false, FHitResult* = nullptr, ETeleportType = ETeleportType::None); bool SetActorRotation(FRotator, ETeleportType = ETeleportType::None); bool SetActorLocationAndRotation(FVector, FRotator, bool = false, FHitResult* = nullptr, ETeleportType = ETeleportType::None); void FinishSpawning(const FTransform&); virtual FVector GetVelocity() const; FBox GetComponentsBoundingBox(bool = false, bool = false) const;
	void SetReplicateMovement(bool); void SetNetUpdateFrequency(float); void SetMinNetUpdateFrequency(float); void SetPhysicsReplicationMode(EPhysicsReplicationMode); UGameInstance* GetGameInstance() const; template <class T> T* GetGameInstance() const; bool IsPendingKillPending() const;
	// Real members with common names, listed so that shadowing them is caught here too.
	TObjectPtr<AActor> Owner; TObjectPtr<APawn> Instigator; TArray<FName> Tags, Layers; TArray<TObjectPtr<AActor>> Children; float CustomTimeDilation;
};
struct APlayerController; struct APlayerState; struct AController : AActor { APawn* GetPawn() const; void SetControlRotation(const FRotator&); FRotator GetControlRotation() const; bool IsLocalController() const; virtual void SetPawn(APawn*); TObjectPtr<APlayerState> PlayerState; };
struct APawn : AActor { float BaseEyeHeight; AController* GetController() const; template <class T> T* GetController() const; bool IsLocallyControlled() const; FRotator GetBaseAimRotation() const; FRotator GetControlRotation() const; FVector GetPawnViewLocation() const; void AddMovementInput(FVector, float = 1, bool = false); void AddControllerYawInput(float); void AddControllerPitchInput(float); virtual void SetupPlayerInputComponent(UInputComponent*); TObjectPtr<AController> Controller; };
struct UCharacterMovementComponent : UActorComponent { float MaxWalkSpeed, MaxAcceleration, BrakingDecelerationWalking, GroundFriction, JumpZVelocity, AirControl, GravityScale; uint8 bUseControllerDesiredRotation : 1; bool IsFalling() const; bool IsMovingOnGround() const; }; struct USkeletalMeshComponent;
struct ACharacter : APawn { UCapsuleComponent* GetCapsuleComponent() const; UCharacterMovementComponent* GetCharacterMovement() const; void Jump(); void StopJumping(); void LaunchCharacter(FVector, bool, bool); TObjectPtr<USkeletalMeshComponent> Mesh; float CrouchedEyeHeight; };
struct ACameraActor : AActor { static UClass* StaticClass(); UCameraComponent* GetCameraComponent() const; }; struct APlayerCameraManager : AActor { FVector GetCameraLocation() const; };
struct AGameStateBase : AActor { double GetServerWorldTimeSeconds() const; TArray<TObjectPtr<APlayerState>> PlayerArray; }; struct FUniqueNetIdRepl; struct AGameSession;
struct AGameModeBase : AActor { TSubclassOf<APawn> DefaultPawnClass; TSubclassOf<APlayerController> PlayerControllerClass; TSubclassOf<AGameStateBase> GameStateClass; uint8 bStartPlayersAsSpectators : 1; template <class T> T* GetGameState() const; virtual void InitGame(const FString&, const FString&, FString&); virtual void PreLogin(const FString&, const FString&, const FUniqueNetIdRepl&, FString&); virtual void RestartPlayer(AController*); virtual APawn* SpawnDefaultPawnAtTransform_Implementation(AController*, const FTransform&); virtual void RestartPlayerAtTransform(AController*, const FTransform&); virtual int32 GetNumPlayers(); TObjectPtr<AGameSession> GameSession; TObjectPtr<AGameStateBase> GameState; FString OptionsString; };
template <class T> struct TActorIterator { TActorIterator(const UWorld*, TSubclassOf<AActor> = {}); T* operator*() const; T* operator->() const; TActorIterator& operator++(); explicit operator bool() const; };
struct AWorldSettings : AActor { uint8 bGlobalGravitySet : 1, bWorldGravitySet : 1; float GlobalGravityZ, WorldGravityZ; };
struct UWorld : UObject
{
	uint8 bIsTearingDown : 1; struct AWorldSettings* GetWorldSettings(bool = false, bool = true) const; float GetGravityZ() const; 	ENetMode GetNetMode() const; UGameInstance* GetGameInstance() const; double GetTimeSeconds() const; float GetDeltaSeconds() const; AGameStateBase* GetGameState() const; template <class T> T* GetGameState() const; template <class T> T* GetAuthGameMode() const; struct UGameViewportClient* GetGameViewport() const;
	template <class T> T* SpawnActor(UClass*, const FTransform&, const FActorSpawnParameters& = {}); template <class T> T* SpawnActor(UClass*, const FVector&, const FRotator&, const FActorSpawnParameters& = {}); template <class T> T* SpawnActorDeferred(UClass*, const FTransform&, AActor* = nullptr, APawn* = nullptr, ESpawnActorCollisionHandlingMethod = ESpawnActorCollisionHandlingMethod::Undefined);
	bool LineTraceSingleByObjectType(FHitResult&, const FVector&, const FVector&, const FCollisionObjectQueryParams&, const FCollisionQueryParams&) const; bool SweepSingleByChannel(FHitResult&, const FVector&, const FVector&, const FQuat&, ECollisionChannel, const FCollisionShape&, const FCollisionQueryParams&) const;
};
struct USubsystem : UObject {}; struct UGameInstanceSubsystem : USubsystem {}; struct UNetDriver; namespace ENetworkFailure { enum Type { X }; } namespace ETravelFailure { enum Type { X }; }
struct UGameInstance : UObject { virtual void Init(); template <class T> T* GetSubsystem() const; APlayerController* GetFirstLocalPlayerController(const UWorld* = nullptr) const; };
enum class EGetWorldErrorMode { ReturnNull }; struct UEngine : UObject { UWorld* GetWorldFromContextObject(const UObject*, EGetWorldErrorMode) const; TMulti<UWorld*, UNetDriver*, ENetworkFailure::Type, const FString&>& OnNetworkFailure(); TMulti<UWorld*, ETravelFailure::Type, const FString&>& OnTravelFailure(); }; extern UEngine* GEngine;
struct USaveGame : UObject {};
struct UGameplayStatics { static USaveGame* LoadGameFromSlot(const FString&, int32); static USaveGame* CreateSaveGameObject(TSubclassOf<USaveGame>); static bool SaveGameToSlot(USaveGame*, const FString&, int32); static void OpenLevel(const UObject*, FName, bool = true, FString = FString()); static APlayerCameraManager* GetPlayerCameraManager(const UObject*, int32); static UAudioComponent* SpawnSoundAtLocation(const UObject*, USoundBase*, FVector, FRotator = FRotator::ZeroRotator, float = 1, float = 1, float = 0, USoundAttenuation* = nullptr); static UAudioComponent* SpawnSound2D(const UObject*, USoundBase*, float = 1, float = 1); static UAudioComponent* SpawnSoundAttached(USoundBase*, USceneComponent*, FName = NAME_None, FVector = FVector(), EAttachLocation::Type = EAttachLocation::KeepRelativeOffset, bool = false, float = 1, float = 1, float = 0, USoundAttenuation* = nullptr); };
namespace EQuitPreference { enum Type { Quit }; } struct UKismetSystemLibrary { static void QuitGame(const UObject*, APlayerController*, EQuitPreference::Type, bool); };
enum ETravelType { TRAVEL_Absolute };

// Slate --------------------------------------------------------------------------------------------------------------
struct FGeometry; struct FKeyEvent { FKey GetKey() const; }; struct FReply { static FReply Handled(); static FReply Unhandled(); }; struct EVisibility { static const EVisibility Visible, Collapsed, Hidden, HitTestInvisible, SelfHitTestInvisible; bool operator==(const EVisibility&) const; };
struct FMargin { FMargin(); FMargin(float); FMargin(float, float); FMargin(float, float, float, float); }; struct FOptionalSize { FOptionalSize(); FOptionalSize(float); }; struct FSlateColor { FSlateColor(); FSlateColor(const FLinearColor&); };
template <class T> struct TAttribute { TAttribute(); TAttribute(const T&); template <class U, class = std::enable_if_t<std::is_convertible_v<U, T> && !std::is_same_v<std::decay_t<U>, TAttribute>>> TAttribute(const U&); T Get() const; template <class F> static TAttribute CreateLambda(F) { static_assert(std::is_invocable_r_v<T, F>); return {}; } };
enum class EActiveTimerReturnType { Stop, Continue };
struct SWidget { virtual ~SWidget(); virtual void Tick(const FGeometry&, const double, const float); virtual bool SupportsKeyboardFocus() const; virtual FReply OnKeyDown(const FGeometry&, const FKeyEvent&); void SetVisibility(TAttribute<EVisibility>); void RegisterActiveTimer(float, TDelegate<EActiveTimerReturnType(double, float)>); TOptional<int> Cursor; };
using FWidgetActiveTimerDelegate = TDelegate<EActiveTimerReturnType(double, float)>;
struct SNullWidget { static TSharedRef<SWidget> NullWidget; };
enum EHorizontalAlignment { HAlign_Fill, HAlign_Left, HAlign_Center, HAlign_Right }; enum EVerticalAlignment { VAlign_Fill, VAlign_Top, VAlign_Center, VAlign_Bottom }; namespace ETextJustify { enum Type { Left, Center }; } namespace ETextCommit { enum Type { Default, OnEnter }; }
#define FAKE_ATTR(T, N) WidgetArgs& N(TAttribute<T>); template <class F> WidgetArgs& N##_Lambda(F) { static_assert(std::is_invocable_r_v<T, F>); return *static_cast<WidgetArgs*>(this); } template <class U, class C> requires std::is_base_of_v<C, U> WidgetArgs& N(const U*, T (C::*)() const) { return *static_cast<WidgetArgs*>(this); } static_assert(true)
#define FAKE_ARG(T, N) WidgetArgs& N(T); static_assert(true)
#define FAKE_EVENT(N, R, ...) template <class F> WidgetArgs& N##_Lambda(F) { static_assert(std::is_invocable_r_v<R, F __VA_OPT__(,) __VA_ARGS__>); return *static_cast<WidgetArgs*>(this); } static_assert(true)
template <class WidgetArgs> struct TBaseArgs { FAKE_ATTR(EVisibility, Visibility); FAKE_ATTR(bool, IsEnabled); };
#define SLATE_BEGIN_ARGS(W) struct FArguments : TBaseArgs<FArguments> { using WidgetArgs = FArguments; FArguments()
#define SLATE_ARGUMENT(T, N) T _##N; WidgetArgs& N(T);
#define SLATE_END_ARGS() };
struct FFakeContent { template <class A> static A& Set(A&); };
template <class Me> struct TFakeSlot { Me& HAlign(EHorizontalAlignment); Me& VAlign(EVerticalAlignment); Me& Padding(TAttribute<FMargin>); Me& Padding(float, float); Me& Padding(float, float, float, float); Me& AutoHeight(); Me& AutoWidth(); Me& FillWidth(float); Me& FillHeight(float); Me& operator[](const TSharedRef<SWidget>&); };
struct FFakeOverlaySlot { FFakeOverlaySlot& HAlign(EHorizontalAlignment); FFakeOverlaySlot& VAlign(EVerticalAlignment); FFakeOverlaySlot& Padding(TAttribute<FMargin>); FFakeOverlaySlot& Padding(float, float); FFakeOverlaySlot& Padding(float, float, float, float); FFakeOverlaySlot& operator[](const TSharedRef<SWidget>&); };
struct FFakeVSlot { FFakeVSlot& HAlign(EHorizontalAlignment); FFakeVSlot& VAlign(EVerticalAlignment); FFakeVSlot& Padding(TAttribute<FMargin>); FFakeVSlot& Padding(float, float); FFakeVSlot& Padding(float, float, float, float); FFakeVSlot& AutoHeight(); FFakeVSlot& FillHeight(float); FFakeVSlot& operator[](const TSharedRef<SWidget>&); };
struct FFakeHSlot { FFakeHSlot& HAlign(EHorizontalAlignment); FFakeHSlot& VAlign(EVerticalAlignment); FFakeHSlot& Padding(TAttribute<FMargin>); FFakeHSlot& Padding(float, float); FFakeHSlot& Padding(float, float, float, float); FFakeHSlot& AutoWidth(); FFakeHSlot& FillWidth(float); FFakeHSlot& operator[](const TSharedRef<SWidget>&); };
#define FAKE_PANEL(S) struct FArguments : TBaseArgs<FArguments> { FArguments& operator+(const S&); }; static S Slot(); S AddSlot()
#define FAKE_LEAF struct FArguments : TBaseArgs<FArguments>
#define FAKE_CHILD FArguments& operator[](const TSharedRef<SWidget>&)
struct SOverlay : SWidget { FAKE_PANEL(FFakeOverlaySlot); }; struct SVerticalBox : SWidget { FAKE_PANEL(FFakeVSlot); }; struct SHorizontalBox : SWidget { FAKE_PANEL(FFakeHSlot); }; struct SScrollBox : SWidget { FAKE_PANEL(FFakeOverlaySlot); };
struct SCompoundWidget : SWidget { struct { FFakeOverlaySlot operator[](const TSharedRef<SWidget>&); } ChildSlot; TAttribute<FSlateColor> ForegroundColor; };
struct FSlateBrush {}; struct FSlateRoundedBoxBrush : FSlateBrush { FSlateRoundedBoxBrush(const FLinearColor&, float); FSlateRoundedBoxBrush(const FLinearColor&, float, const FLinearColor&, float); }; struct FSlateColorBrush : FSlateBrush { FSlateColorBrush(const FLinearColor&); };
struct FCompositeFont {}; enum class EFontHinting : uint8 { Default }; enum class EFontLoadingPolicy : uint8 { LazyLoad }; struct FStandaloneCompositeFont : FCompositeFont { FStandaloneCompositeFont(const FName, const FString&, const EFontHinting, const EFontLoadingPolicy); }; struct FSlateFontInfo { FSlateFontInfo(TSharedPtr<const FCompositeFont>, const float); };
struct FButtonStyle { FButtonStyle& SetNormal(const FSlateBrush&); FButtonStyle& SetHovered(const FSlateBrush&); FButtonStyle& SetPressed(const FSlateBrush&); FButtonStyle& SetDisabled(const FSlateBrush&); FButtonStyle& SetNormalPadding(const FMargin&); FButtonStyle& SetPressedPadding(const FMargin&); }; struct FTextBlockStyle { FTextBlockStyle& SetFont(const FSlateFontInfo&); FTextBlockStyle& SetColorAndOpacity(const FSlateColor&); };
struct SBox : SWidget { FAKE_LEAF { using WidgetArgs = FArguments; FAKE_ATTR(FOptionalSize, WidthOverride); FAKE_ATTR(FOptionalSize, HeightOverride); FAKE_ATTR(FOptionalSize, MaxDesiredHeight); FAKE_ATTR(FMargin, Padding); FAKE_ARG(EHorizontalAlignment, HAlign); FAKE_ARG(EVerticalAlignment, VAlign); FAKE_CHILD; }; void SetContent(const TSharedRef<SWidget>&); };
struct SBorder : SWidget { FAKE_LEAF { using WidgetArgs = FArguments; FAKE_ATTR(const FSlateBrush*, BorderImage); FAKE_ATTR(FSlateColor, BorderBackgroundColor); FAKE_ATTR(FMargin, Padding); FAKE_ARG(EHorizontalAlignment, HAlign); FAKE_CHILD; }; };
struct SImage : SWidget { FAKE_LEAF { using WidgetArgs = FArguments; FAKE_ATTR(const FSlateBrush*, Image); FAKE_ATTR(FSlateColor, ColorAndOpacity); }; }; struct SSpacer : SWidget { FAKE_LEAF { using WidgetArgs = FArguments; FAKE_ATTR(FVector2D, Size); }; };
struct STextBlock : SWidget { FAKE_LEAF { using WidgetArgs = FArguments; FAKE_ATTR(FText, Text); FAKE_ATTR(FSlateFontInfo, Font); FAKE_ATTR(FSlateColor, ColorAndOpacity); FAKE_ATTR(float, WrapTextAt); FAKE_ATTR(ETextJustify::Type, Justification); FAKE_ATTR(FVector2D, ShadowOffset); FAKE_ATTR(FLinearColor, ShadowColorAndOpacity); FAKE_ATTR(float, LineHeightPercentage); }; };
struct SButton : SWidget { FAKE_LEAF { using WidgetArgs = FArguments; FAKE_ARG(const FButtonStyle*, ButtonStyle); FAKE_ATTR(FMargin, ContentPadding); FAKE_ARG(EHorizontalAlignment, HAlign); FAKE_EVENT(OnClicked, FReply); FAKE_CHILD; }; };
struct SSlider : SWidget { FAKE_LEAF { using WidgetArgs = FArguments; FAKE_ARG(float, MinValue); FAKE_ARG(float, MaxValue); FAKE_ATTR(float, StepSize); FAKE_ATTR(float, Value); FAKE_ATTR(FSlateColor, SliderBarColor); FAKE_ATTR(FSlateColor, SliderHandleColor); FAKE_EVENT(OnValueChanged, void, float); FAKE_EVENT(OnMouseCaptureEnd, void); FAKE_EVENT(OnControllerCaptureEnd, void); }; };
struct SEditableTextBox : SWidget { FAKE_LEAF { using WidgetArgs = FArguments; FAKE_ATTR(FText, Text); FAKE_ATTR(FText, HintText); FAKE_ATTR(FSlateFontInfo, Font); FAKE_ATTR(FMargin, Padding); FAKE_EVENT(OnTextCommitted, void, const FText&, ETextCommit::Type); }; FText GetText() const; void SetError(const FText&); };
struct SInputKeySelector : SWidget { FAKE_LEAF { using WidgetArgs = FArguments; FAKE_ARG(const FButtonStyle*, ButtonStyle); FAKE_ARG(const FTextBlockStyle*, TextStyle); FAKE_ATTR(FInputChord, SelectedKey); FAKE_ARG(bool, AllowModifierKeys); FAKE_ARG(bool, AllowGamepadKeys); FAKE_ARG(bool, EscapeCancelsSelection); FAKE_ATTR(FText, KeySelectionText); FAKE_EVENT(OnKeySelected, void, const FInputChord&); }; };
template <class W> struct TFakeDecl { template <class P> TFakeDecl& Expose(P& Out) { Out = std::declval<TSharedRef<W>>; return *this; } TSharedRef<W> operator<<=(const typename W::FArguments&) const; };
template <class W, class P> TFakeDecl<W> FakeExpose(TSharedPtr<P>&) { static_assert(std::is_convertible_v<W*, P*>); return {}; }
#define SNew(W, ...) TFakeDecl<W>() <<= W::FArguments()
#define SAssignNew(V, W, ...) FakeExpose<W>(V) <<= W::FArguments()

struct FInputModeDataBase {}; struct FInputModeGameOnly : FInputModeDataBase {}; struct FInputModeUIOnly : FInputModeDataBase { FInputModeUIOnly& SetWidgetToFocus(TSharedPtr<SWidget>); };
struct ULocalPlayer : UObject { template <class T> T* GetSubsystem() const; }; struct UEnhancedInputLocalPlayerSubsystem : USubsystem { void AddMappingContext(const UInputMappingContext*, int32); void RequestRebuildControlMappings(); };
struct APlayerController : AController { static UClass* StaticClass(); void ClientTravel(const FString&, ETravelType); ULocalPlayer* GetLocalPlayer() const; void SetInputMode(const FInputModeDataBase&); void SetShowMouseCursor(bool); virtual bool SetPause(bool); void FlushPressedKeys(); virtual void SetupInputComponent(); virtual void PlayerTick(float); void SetViewTarget(AActor*); TObjectPtr<ULocalPlayer> Player; };
struct UGameViewportClient : UObject { void AddViewportWidgetContent(TSharedRef<SWidget>, int32 = 0); void RemoveViewportWidgetContent(TSharedRef<SWidget>); };
namespace EWindowMode { enum Type { Fullscreen, WindowedFullscreen, Windowed }; } struct UGameUserSettings : UObject { static UGameUserSettings* GetGameUserSettings(); int32 GetOverallScalabilityLevel() const; void SetOverallScalabilityLevel(int32); void ApplySettings(bool); EWindowMode::Type GetFullscreenMode() const; void SetFullscreenMode(EWindowMode::Type); void SetVSyncEnabled(bool); bool IsVSyncEnabled() const; };
struct FInternetAddr { FString ToString(bool) const; }; struct ISocketSubsystem { static ISocketSubsystem* Get(FName = NAME_None); TSharedRef<FInternetAddr> GetLocalHostAddr(FOutputDevice&, bool&); };
