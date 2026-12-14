import React from "react";
import { Composition } from "remotion";
import { Avatar } from "./avatar";
import { FoodSlide, type FoodSlideProps } from "./food-slide";
import { FPS, TOTAL_FRAMES } from "./shots";
import { LAYOUT, Slide, type SlideProps } from "./slide";
import { Trailer, type Props } from "./trailer";
import { TipVideoComposition, type TipVideoProps, tipVideoDuration } from "./tip-video";
import { TIP_VIDEOS } from "./tip-videos";
import { RingTest } from "./ring-test";
import { ThreeMarketingVideo, type ThreeMarketingVideoProps, THREE_MARKETING_VIDEOS } from "./three-marketing-video";
import { FeatureVideoCompositions } from "./feature-videos";
import { CarouselSlide, END_CARD_SETTLED_FRAME, type CarouselSlideProps } from "./carousel-slide";

// The rings mark sweeps in over its first 0.6 s; stills are taken at frame 30, after it settles.
const STILL_FRAMES = 31;

const defaultProps: Props = { safeZones: false };

const slideProps: SlideProps = { format: "tiktok", set: 1, index: 1, safeZones: false, copy: "short" };

const foodSlideProps: FoodSlideProps = { set: 1, index: 1 };

const carouselSlideProps: CarouselSlideProps = { post: "chick-fil-a-protein", index: 1 };

export const Root: React.FC = () => (
  <>
    <Composition id="Trailer" component={Trailer} width={1080} height={1920} fps={FPS} durationInFrames={TOTAL_FRAMES} defaultProps={defaultProps} />
    <Composition id="Slide" component={Slide} width={1080} height={1920} fps={FPS} durationInFrames={STILL_FRAMES} defaultProps={slideProps}
      calculateMetadata={({ props }) => ({ width: 1080, height: LAYOUT[props.format].height, durationInFrames: STILL_FRAMES })} />
    <Composition id="FoodSlide" component={FoodSlide} width={1080} height={1920} fps={FPS} durationInFrames={STILL_FRAMES} defaultProps={foodSlideProps} />
    {TIP_VIDEOS.map((video, index) => {
      const props: TipVideoProps = { video: video.id };

      return <Composition key={video.id} id={`TipVideo${index + 1}`} component={TipVideoComposition}
        width={1080} height={1920} fps={FPS} durationInFrames={tipVideoDuration(video)} defaultProps={props} />;
    })}
    {THREE_MARKETING_VIDEOS.map((video) => {
      const props: ThreeMarketingVideoProps = { video: video.id };

      return <Composition key={video.id} id={video.composition} component={ThreeMarketingVideo}
        width={1080} height={1920} fps={FPS} durationInFrames={video.durationSeconds * FPS} defaultProps={props} />;
    })}
    <Composition id="CarouselSlide" component={CarouselSlide} width={1080} height={1920} fps={FPS} durationInFrames={END_CARD_SETTLED_FRAME + 1} defaultProps={carouselSlideProps} />
    <FeatureVideoCompositions />
    <Composition id="RingTest" component={RingTest} width={2880} height={1920} fps={FPS} durationInFrames={1} />
    <Composition id="Avatar" component={Avatar} width={1080} height={1080} fps={FPS} durationInFrames={STILL_FRAMES} />
  </>
);
