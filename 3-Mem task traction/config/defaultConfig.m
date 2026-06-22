function cfg = defaultConfig(rootDir)
if nargin < 1
    rootDir = fileparts(fileparts(mfilename('fullpath')));
end

cfg.baseFolder = fullfile(rootDir, 'data');
cfg.inputRoot = 'Mem';

cfg.frame.startIndex = 1;
cfg.frame.endIndex = 40;
cfg.frame.interval = 1;

cfg.region.upperLeft = [1, 1];
cfg.region.lowerRight = [1024, 1224];
cfg.downsample.block = [28, 34];

cfg.feature.mode = 'adaptive';
cfg.feature.fallbackFull = true;
cfg.feature.gradient.gLow = 30e-6;
cfg.feature.gradient.gHigh = 330e-6;
cfg.feature.gradient.readVoltage = 0.2;
cfg.feature.gradient.binCount = 32;

cfg.model.dt = 50e-9;
cfg.model.thresholdLow = 2;
cfg.model.thresholdHigh = 7;
cfg.model.earlyLimit = 150;
cfg.model.earlyThresholds = [4, 6];
cfg.model.lateThresholds = [9, 12];

cfg.device = defaultDeviceParams();

cfg.roi.threshold = 9000;
cfg.roi.minCells = 30;
cfg.roi.mergeBlocks = 2;

cfg.prediction.motionScale = 1.0;
cfg.prediction.maxShift = 260;
cfg.prediction.expand = 0;
cfg.prediction.minEnergy = 1e-10;

cfg.visual.lineWidth = 3;
cfg.visual.unionLineWidth = 4;
cfg.visual.roiColor = [255, 0, 0];
cfg.visual.predColor = [255, 255, 0];
cfg.visual.unionColor = [0, 255, 0];
end
