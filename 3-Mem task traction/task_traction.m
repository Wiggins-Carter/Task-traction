clear; clc;

rootDir = fileparts(mfilename('fullpath'));
addpath(genpath(fullfile(rootDir, 'src')));
addpath(genpath(fullfile(rootDir, 'config')));

cfg = defaultConfig(rootDir);
paths = prepareProject(cfg);

[s0Files, dopFiles] = listLightFieldFrames(paths.s0, paths.dop, cfg.frame);
numFrames = min(numel(s0Files), numel(dopFiles));
if numFrames < 2
    error('Not enough paired frames.');
end

p = cfg.device;
w = [];
prevFrame = [];
prevBoxes = zeros(0, 4);
predForCurrent = zeros(0, 4);
lastValidBoxes = zeros(0, 4);
lastR = [];
resistances_over_time = cell(1, numFrames - 1);

for k = 1:numFrames
    s0 = imread(s0Files{k});
    dop = imread(dopFiles{k});

    refSize = [size(dop, 1), size(dop, 2)];
    featureMask = roiUnionMask(prevBoxes, predForCurrent, refSize, cfg.feature.fallbackFull);
    [selected, ~] = selectLightField(s0, dop, featureMask, cfg.feature);
    imwrite(selected, fullfile(paths.selected, sprintf('%04d.jpg', k)));

    currFrame = preprocessFrame(selected, cfg);
    if isempty(w)
        w = p.wini * ones(size(currFrame));
        prevFrame = currFrame;
        continue;
    end

    stepId = k - 1;
    drive = frameDriveMap(prevFrame, currFrame, thresholdsAt(stepId, cfg.model));
    [gateBoxes, fullDrive] = modulationBoxes(predForCurrent, prevBoxes, lastValidBoxes, stepId);
    drive = applyDriveGate(drive, gateBoxes, refSize, cfg, fullDrive);

    w = updateDeviceStateFast(w, drive, cfg.model.dt, p);
    R = resistanceMap(w, p);
    resistances_over_time{stepId} = R;

    roiBoxes = extractRoiBoxes(R, refSize, cfg.roi);
    writeNpyInt32(fullfile(paths.boxes, sprintf('%04d.npy', stepId)), int32(roiBoxes));
    distillated = drawBoxes(selected, roiBoxes, cfg.visual.roiColor, cfg.visual.lineWidth);
    imwrite(distillated, fullfile(paths.distilled, sprintf('%04d.jpg', stepId)));

    if ~isempty(lastR)
        predBoxes = predictNextBoxes(lastR, R, roiBoxes, refSize, cfg.prediction);
        unionBoxes = mergeBoxUnion([roiBoxes; predBoxes], refSize);
        predVis = drawBoxes(selected, roiBoxes, cfg.visual.roiColor, cfg.visual.lineWidth);
        predVis = drawBoxes(predVis, predBoxes, cfg.visual.predColor, cfg.visual.lineWidth);
        predVis = drawBoxes(predVis, unionBoxes, cfg.visual.unionColor, cfg.visual.unionLineWidth);
        imwrite(predVis, fullfile(paths.prediction, sprintf('%04d.jpg', stepId)));
        predForCurrent = predBoxes;
    else
        predForCurrent = zeros(0, 4);
    end

    prevBoxes = roiBoxes;
    if ~isempty(roiBoxes)
        lastValidBoxes = roiBoxes;
    end
    prevFrame = currFrame;
    lastR = R;
end

save(fullfile(paths.base, 'resistances_over_time.mat'), 'resistances_over_time', '-v7.3');
fprintf('Done. %d frames processed.\n', numFrames);
fprintf('Results: %s\n', paths.base);
