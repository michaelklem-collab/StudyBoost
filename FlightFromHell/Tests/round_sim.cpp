// Plays thousands of rounds. Without --check it prints what happened; with it, it fails if the game's out of balance.
#include "bots.h"
#include <algorithm>
#include <cstdio>
#include <cstring>
#include <map>
using namespace ff;
int main(int Argc, char** Argv)
{
	const bool bCheck = Argc > 1 && !std::strcmp(Argv[1], "--check");
	int Bad = 0;
	for (int Mode = 0; Mode < static_cast<int>(ModeId::Count); ++Mode)
	{
		for (const int Players : {1, 2, 4, 6})
		{
			std::vector<float> Minutes;
			std::map<int, int> Ends;
			float Crashes = 0, Events = 0;
			const int Runs = 90;
			for (int I = 0; I < Runs; ++I)
			{
				Bots B(static_cast<uint32_t>(I * 13 + Mode * 7777 + Players), Players, .35f + .6f * static_cast<float>(I % 10) / 9, static_cast<ModeId>(Mode), Hardness::Normal);
				B.Play();
				Minutes.push_back(B.R.Total / 60);
				++Ends[B.R.Ending];
				Crashes += static_cast<float>(B.R.Crashes);
				Events += B.R.Airtime;
			}
			std::sort(Minutes.begin(), Minutes.end());
			std::printf("%-18s %d players: minutes %4.1f / %4.1f / %4.1f  crashes %.1f  air %.1f  ", GetMode(static_cast<ModeId>(Mode)).Name, Players, double(Minutes[Runs / 10]), double(Minutes[Runs / 2]), double(Minutes[Runs * 9 / 10]), double(Crashes / Runs), double(Events / Runs / 60));
			for (const auto& [E, N] : Ends) { std::printf(" %d:%d", E, N); }
			std::printf("\n");
			const float Mid = Minutes[Runs / 2];
			if (Ends.count(EndNone)) { std::printf("   some never ended\n"); ++Bad; }
			if (Mode == 0 && (Mid < 13.5f || Mid > 27)) { std::printf("   length is off\n"); ++Bad; }
			if (Mode != 1 && Ends[EndDisaster] * 10 > Runs * 5) { std::printf("   too hard\n"); ++Bad; }
		}
	}
	return bCheck ? Bad != 0 : 0;
}
