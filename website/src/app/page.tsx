import { AppScreensShowcase } from "@/components/AppScreensShowcase";
import { DownloadClose } from "@/components/DownloadClose";
import { EverydayGuide } from "@/components/EverydayGuide";
import { GardenFacts } from "@/components/GardenFacts";
import { HeroStage } from "@/components/HeroStage";
import { ScrollProgressBar } from "@/components/ScrollProgressBar";
import { SiteFooter } from "@/components/SiteFooter";
import { SiteHeader } from "@/components/SiteHeader";

export default function Home() {
  return (
    <div className="page-shell">
      <ScrollProgressBar />
      <SiteHeader />
      <main className="page-main">
        <HeroStage />
        <GardenFacts />
        <AppScreensShowcase />
        <EverydayGuide />
        <DownloadClose />
      </main>
      <SiteFooter />
    </div>
  );
}
