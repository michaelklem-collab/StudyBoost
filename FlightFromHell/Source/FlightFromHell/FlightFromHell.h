#pragma once
#include "CoreMinimal.h"

// Unreal turns some of Microsoft's style warnings into errors: names that hide a longer-lived one, and conversions that
// round. Which ones depends on the engine and compiler version, and none of them is a mistake here.
#if defined(_MSC_VER) && !defined(__clang__)
#pragma warning(disable : 4244 4267 4305 4456 4457 4458 4459)
#endif

DECLARE_LOG_CATEGORY_EXTERN(LogFlightFromHell, Log, All);
