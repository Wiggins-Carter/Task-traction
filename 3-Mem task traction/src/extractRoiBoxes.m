function boxes = extractRoiBoxes(R, imageSize, roiCfg)
cellMask = R < roiCfg.threshold;
components = cellComponents(cellMask);
if isempty(components)
    boxes = zeros(0, 4);
    return;
end
components = components(components(:,5) >= roiCfg.minCells, :);
if isempty(components)
    boxes = zeros(0, 4);
    return;
end
boxes = cellBoxesToPixelBoxes(components, size(cellMask), imageSize);
boxes = mergeBoxes(boxes, roiCfg.mergeBlocks);
boxes = round(boxes);
end

function comps = cellComponents(mask)
[H, W] = size(mask);
vis = false(H, W);
comps = zeros(0, 5);
active = nnz(mask);
if active == 0
    return;
end
for r = 1:H
    for c = 1:W
        if ~mask(r,c) || vis(r,c)
            continue;
        end
        q = zeros(active, 2);
        q(1,:) = [r c];
        vis(r,c) = true;
        head = 1; tail = 1;
        rmin = r; rmax = r; cmin = c; cmax = c; n = 0;
        while head <= tail
            rr = q(head,1); cc = q(head,2); head = head + 1; n = n + 1;
            rmin = min(rmin, rr); rmax = max(rmax, rr);
            cmin = min(cmin, cc); cmax = max(cmax, cc);
            for dr = -1:1
                for dc = -1:1
                    if dr == 0 && dc == 0, continue; end
                    nr = rr + dr; nc = cc + dc;
                    if nr < 1 || nr > H || nc < 1 || nc > W, continue; end
                    if mask(nr,nc) && ~vis(nr,nc)
                        tail = tail + 1;
                        q(tail,:) = [nr nc];
                        vis(nr,nc) = true;
                    end
                end
            end
        end
        comps(end+1,:) = [rmin cmin rmax cmax n]; %#ok<AGROW>
    end
end
end

function boxes = cellBoxesToPixelBoxes(comps, cellSize, imageSize)
[yS, yE] = axisBlocks(imageSize(1), cellSize(1));
[xS, xE] = axisBlocks(imageSize(2), cellSize(2));
boxes = zeros(size(comps,1), 4);
for i = 1:size(comps,1)
    r1 = comps(i,1); c1 = comps(i,2); r2 = comps(i,3); c2 = comps(i,4);
    x1 = xS(c1); x2 = xE(c2);
    y1 = yS(r1); y2 = yE(r2);
    boxes(i,:) = [x1 - 1, y1 - 1, x2 - x1 + 1, y2 - y1 + 1];
end
end
