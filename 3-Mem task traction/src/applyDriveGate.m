function V = applyDriveGate(V, boxes, imageSize, cfg, fullDrive)
if nargin < 5
    fullDrive = false;
end
if fullDrive
    return;
end
V0 = frameDriveMap(zeros(size(V)), zeros(size(V)), [cfg.model.thresholdLow cfg.model.thresholdHigh]);
if isempty(boxes)
    V = V0;
    return;
end
cellMask = boxesToCellMask(boxes, size(V), imageSize);
if ~any(cellMask(:))
    V = V0;
    return;
end
V(~cellMask) = V0(~cellMask);
end
