function [visibleSlots, detections] = detectParkingSlots(uavPosition, parkingArea, config)
%% detectParkingSlots - Simulates computer vision detection of parking slots
% Input: uavPosition - current UAV position [x, y, z]
%        parkingArea - parking area structure
%        config - configuration structure
% Output: visibleSlots - Nx2 matrix of [row, col] indices of visible slots
%         detections - structure with detection results

    altitude = uavPosition(3);
    
    % Check if altitude is within detection range
    if altitude < config.minDetectionAlt || altitude > config.maxDetectionAlt
        visibleSlots = [];
        detections = struct('occupancy', [], 'confidence', []);
        return;
    end
    
    % Calculate camera field of view at current altitude
    fovRadians = deg2rad(config.cameraFOV);
    fovRadius = altitude * tan(fovRadians / 2);
    
    % Find slots within FOV
    visibleSlots = [];
    occupancyDetected = [];
    confidenceScores = [];
    
    for row = 1:config.parkingRows
        for col = 1:config.parkingCols
            % Get slot position
            slotPos = squeeze(parkingArea.slotPositions(row, col, :));
            
            % Calculate distance from UAV ground projection to slot
            distance = norm([uavPosition(1) - slotPos(1), ...
                           uavPosition(2) - slotPos(2)]);
            
            % Check if slot is within FOV
            if distance <= fovRadius
                visibleSlots = [visibleSlots; row, col];
                
                % Simulate detection with accuracy
                trueOccupancy = parkingArea.groundTruth(row, col);
                
                % Detection accuracy depends on altitude and distance
                altitudeFactor = 1 - ((altitude - config.minDetectionAlt) / ...
                                     (config.maxDetectionAlt - config.minDetectionAlt)) * 0.2;
                distanceFactor = 1 - (distance / fovRadius) * 0.15;
                
                baseAccuracy = config.detectionAccuracy * altitudeFactor * distanceFactor;
                baseAccuracy = max(0.7, min(1.0, baseAccuracy)); % Clamp between 70-100%
                
                % Simulate detection with noise
                if rand() < baseAccuracy
                    % Correct detection
                    detectedOccupancy = trueOccupancy;
                    confidence = baseAccuracy + rand() * (1 - baseAccuracy) * 0.5;
                else
                    % False detection
                    detectedOccupancy = ~trueOccupancy;
                    confidence = 0.4 + rand() * 0.3; % Lower confidence for wrong detections
                end
                
                % Ensure confidence is reasonable
                confidence = max(0.5, min(1.0, confidence));
                
                occupancyDetected = [occupancyDetected; detectedOccupancy];
                confidenceScores = [confidenceScores; confidence];
            end
        end
    end
    
    % Package detections
    detections = struct();
    detections.occupancy = occupancyDetected;
    detections.confidence = confidenceScores;
    
    % Apply confidence threshold
    validDetections = confidenceScores >= config.minConfidence;
    visibleSlots = visibleSlots(validDetections, :);
    detections.occupancy = occupancyDetected(validDetections);
    detections.confidence = confidenceScores(validDetections);
end