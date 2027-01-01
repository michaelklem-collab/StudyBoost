#include "LPProfile.h"
#include "LPPlace.h"
#include <algorithm>

namespace lp
{
static const UpgradeDef& Def(UpgradeId Id)
{
	for (const UpgradeDef& U : Upgrades())
	{
		if (U.Id == Id) { return U; }
	}
	return Upgrades().front();
}
bool Owns(const Profile& P, UpgradeId Id) { return (P.Owned & (1u << static_cast<uint32_t>(Id))) != 0; }
BuyResult CanBuy(const Profile& P, UpgradeId Id)
{
	const UpgradeDef& U = Def(Id);
	if (Owns(P, Id)) { return BuyResult::AlreadyOwned; }
	if (P.Reputation < U.Reputation) { return BuyResult::NotTrustedYet; }
	return P.Money < U.Cost ? BuyResult::TooDear : BuyResult::Bought;
}
BuyResult Buy(Profile& P, UpgradeId Id)
{
	const BuyResult R = CanBuy(P, Id);
	if (R == BuyResult::Bought)
	{
		P.Money -= Def(Id).Cost;
		P.Owned |= 1u << static_cast<uint32_t>(Id);
		if (Def(Id).bIsHat) { P.Hat = static_cast<int>(Id); }
	}
	return R;
}
void BankShift(Profile& P, const Report& R)
{
	P.Money += R.Pay;
	P.Reputation += R.Reputation;
	P.BestScore = std::max(P.BestScore, R.Score);
	++P.Day;
}
void Repair(Profile& P)
{
	P.Day = std::max(1, P.Day);
	P.Money = std::max(0, P.Money);
	P.Reputation = std::max(0, P.Reputation);
	if (!PlaceIsOpen(P.Place, P.Day)) { P.Place = 0; }
	P.Owned &= (1u << static_cast<uint32_t>(UpgradeId::Count)) - 1u;
	const bool bRealHat = P.Hat >= static_cast<int>(UpgradeId::HatBowler) && P.Hat < static_cast<int>(UpgradeId::Count);
	if (!bRealHat || !Owns(P, static_cast<UpgradeId>(P.Hat))) { P.Hat = -1; }
}
}
