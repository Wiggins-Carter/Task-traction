function predBoxes = predictNextBoxes(Rprev, Rcurr, boxes, imageSize, predCfg)
boxes = double(boxes);
if isempty(boxes)
    predBoxes = zeros(0, 4);
    return;
end
Gprev = 1 ./ double(Rprev);
Gcurr = 1 ./ double(Rcurr);
cellMask = boxesToCellMask(boxes, size(Rcurr), imageSize);
if ~any(cellMask(:))
    cellMask = true(size(Rcurr));
end
[dxyCell, energy] = motionFromConductance(Gprev, Gcurr, cellMask);
if energy < predCfg.minEnergy
    dxyPix = [0 0];
else
    [cellH, cellW] = meanCellSize(size(Rcurr), imageSize);
    dxyPix = [dxyCell(1) * cellW, dxyCell(2) * cellH] * predCfg.motionScale;
end
n = hypot(dxyPix(1), dxyPix(2));
if n > predCfg.maxShift
    dxyPix = dxyPix ./ n .* predCfg.maxShift;
end
predBoxes = shiftBoxes(boxes, dxyPix, predCfg.expand, imageSize);
end

function [dxy, energy] = motionFromConductance(G0, G1, mask)
dG = (G1 - G0) .* mask;
energy = sum(abs(dG(:)));
pos = max(dG, 0);
neg = max(-dG, 0);
[cPos, mPos] = weightedCentroid(pos);
[cNeg, mNeg] = weightedCentroid(neg);
if mPos > 0 && mNeg > 0
    dxy = cPos - cNeg;
else
    [c0, m0] = weightedCentroid(G0 .* mask);
    [c1, m1] = weightedCentroid(G1 .* mask);
    if m0 > 0 && m1 > 0
        dxy = c1 - c0;
    else
        dxy = [0 0];
    end
end
end

function [c, mass] = weightedCentroid(W)
W = double(W);
mass = sum(W(:));
if mass <= 0
    c = [0 0];
    return;
end
[h, w] = size(W);
[x, y] = meshgrid(1:w, 1:h);
c = [sum(x(:).*W(:))/mass, sum(y(:).*W(:))/mass];
end

function [cellH, cellW] = meanCellSize(cellSize, imageSize)
cellH = imageSize(1) / cellSize(1);
cellW = imageSize(2) / cellSize(2);
end
