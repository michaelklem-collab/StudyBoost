#pragma once
#include "LPShift.h"

namespace lp
{
struct Profile
{
	int Day = 1;
	int Money = 0;
	int Reputation = 0;
	uint32_t Owned = 0; // bit per UpgradeId
	int Hat = -1;       // UpgradeId of the hat worn, or -1
	int BestScore = 0;
	int Place = 0;      // PlaceId
};
bool Owns(const Profile& P, UpgradeId Id);
enum class BuyResult : uint8_t { Bought, AlreadyOwned, TooDear, NotTrustedYet };
BuyResult CanBuy(const Profile& P, UpgradeId Id);
BuyResult Buy(Profile& P, UpgradeId Id);
void BankShift(Profile& P, const Report& R);
/** Makes a profile read from disk safe to use. */
void Repair(Profile& P);
}
