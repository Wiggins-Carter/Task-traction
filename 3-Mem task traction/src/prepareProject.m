function paths = prepareProject(cfg)
paths.base = cfg.baseFolder;
paths.s0 = fullfile(paths.base, cfg.inputRoot, 'S0');
paths.dop = fullfile(paths.base, cfg.inputRoot, 'DOP');
paths.selected = fullfile(paths.base, 'Selected_Light_Field');
paths.boxes = fullfile(paths.base, 'box_outputs');
paths.distilled = fullfile(paths.base, 'distillated information');
paths.prediction = fullfile(paths.base, 'Prediction_Result');

resetFolder(paths.selected);
resetFolder(paths.boxes);
resetFolder(paths.distilled);
resetFolder(paths.prediction);
oldMat = fullfile(paths.base, 'resistances_over_time.mat');
if exist(oldMat, 'file')
    delete(oldMat);
end
end

function resetFolder(folderPath)
if exist(folderPath, 'dir')
    rmdir(folderPath, 's');
end
mkdir(folderPath);
end
