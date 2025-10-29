function parkingArea = initializeParkingArea(config)
%% initializeParkingArea - Creates parking lot structure with slots
% Input: config - configuration structure
% Output: parkingArea - structure containing parking lot information

    parkingArea = struct();
    
    % Total dimensions
    totalWidth = config.parkingCols * config.slotWidth;
    totalLength = config.parkingRows * (config.slotLength + config.laneWidth);
    
    parkingArea.dimensions = [totalLength, totalWidth];
    parkingArea.numSlots = config.parkingRows * config.parkingCols;
    
    % Initialize slot matrix (rows x cols)
    % 0 = empty, 1 = occupied
    rng(42); % For reproducibility
    parkingArea.occupancyMatrix = rand(config.parkingRows, config.parkingCols) ...
        < config.occupancyProbability;
    
    % Store actual occupancy for comparison
    parkingArea.groundTruth = parkingArea.occupancyMatrix;
    
    % Initialize detected occupancy (will be filled during scanning)
    parkingArea.detectedOccupancy = NaN(config.parkingRows, config.parkingCols);
    
    % Initialize confidence matrix
    parkingArea.confidenceMatrix = zeros(config.parkingRows, config.parkingCols);
    
    % Calculate slot positions (centers)
    parkingArea.slotPositions = zeros(config.parkingRows, config.parkingCols, 2);
    
    for row = 1:config.parkingRows
        for col = 1:config.parkingCols
            % X position (along length)
            x = (row - 0.5) * (config.slotLength + config.laneWidth);
            % Y position (along width)
            y = (col - 0.5) * config.slotWidth;
            
            parkingArea.slotPositions(row, col, :) = [x, y];
        end
    end
    
    % Store configuration reference
    parkingArea.config = config;
    
    % Statistics
    numOccupied = sum(parkingArea.occupancyMatrix(:));
    numEmpty = parkingArea.numSlots - numOccupied;
    
    fprintf('  Total slots: %d\n', parkingArea.numSlots);
    fprintf('  Occupied: %d (%.1f%%)\n', numOccupied, ...
        100*numOccupied/parkingArea.numSlots);
    fprintf('  Available: %d (%.1f%%)\n', numEmpty, ...
        100*numEmpty/parkingArea.numSlots);
end