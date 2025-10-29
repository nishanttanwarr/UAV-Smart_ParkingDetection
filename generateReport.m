function generateReport(detectionResults, parkingArea, config)
%% generateReport - Generates a comprehensive mission report
% Input: detectionResults - detection results structure
%        parkingArea - parking area structure
%        config - configuration structure

    if ~config.saveResults
        return;
    end
    
    fprintf('\nGenerating mission report...\n');
    
    % Create report filename with timestamp
    timestamp = datestr(now, 'yyyymmdd_HHMMSS');
    reportFile = fullfile(config.outputFolder, ...
                         sprintf('mission_report_%s.txt', timestamp));
    
    % Open file for writing
    fid = fopen(reportFile, 'w');
    
    %% Report Header
    fprintf(fid, '=====================================================\n');
    fprintf(fid, '   UAV-BASED SMART PARKING DETECTION SYSTEM\n');
    fprintf(fid, '           MISSION REPORT\n');
    fprintf(fid, '=====================================================\n\n');
    fprintf(fid, 'Report Generated: %s\n', datestr(now));
    fprintf(fid, 'Mission ID: UAV-PKG-%s\n', timestamp);
    fprintf(fid, '\n');
    
    %% Mission Configuration
    fprintf(fid, '--- MISSION CONFIGURATION ---\n');
    fprintf(fid, 'Parking Area:\n');
    fprintf(fid, '  Rows: %d\n', config.parkingRows);
    fprintf(fid, '  Columns: %d\n', config.parkingCols);
    fprintf(fid, '  Total Slots: %d\n', parkingArea.numSlots);
    fprintf(fid, '  Area Dimensions: %.1f x %.1f m\n', ...
            parkingArea.dimensions(1), parkingArea.dimensions(2));
    fprintf(fid, '\nUAV Parameters:\n');
    fprintf(fid, '  Cruise Altitude: %.1f m\n', config.cruiseAltitude);
    fprintf(fid, '  Cruise Speed: %.1f m/s\n', config.cruiseSpeed);
    fprintf(fid, '  Camera FOV: %d degrees\n', config.cameraFOV);
    fprintf(fid, '  Path Type: %s\n', config.pathType);
    fprintf(fid, '\n');
    
    %% Flight Performance
    fprintf(fid, '--- FLIGHT PERFORMANCE ---\n');
    fprintf(fid, 'Total Flight Time: %.1f seconds (%.2f minutes)\n', ...
            detectionResults.totalFlightTime, ...
            detectionResults.totalFlightTime/60);
    fprintf(fid, 'Battery Consumption: %.1f%%\n', ...
            100 - detectionResults.finalBattery);
    fprintf(fid, 'Remaining Battery: %.1f%%\n', detectionResults.finalBattery);
    fprintf(fid, '\n');
    
    %% Detection Results
    validMask = ~isnan(parkingArea.detectedOccupancy);
    numDetected = sum(validMask(:));
    coveragePercent = (numDetected / parkingArea.numSlots) * 100;
    
    fprintf(fid, '--- DETECTION RESULTS ---\n');
    fprintf(fid, 'Coverage:\n');
    fprintf(fid, '  Slots Scanned: %d/%d (%.1f%%)\n', ...
            numDetected, parkingArea.numSlots, coveragePercent);
    fprintf(fid, '  Slots Missed: %d (%.1f%%)\n', ...
            parkingArea.numSlots - numDetected, 100 - coveragePercent);
    
    if sum(validMask(:)) > 0
        % Accuracy
        correctDetections = sum(parkingArea.groundTruth(validMask) == ...
                               parkingArea.detectedOccupancy(validMask));
        accuracy = (correctDetections / sum(validMask(:))) * 100;
        
        fprintf(fid, '\nAccuracy:\n');
        fprintf(fid, '  Correct Detections: %d/%d\n', correctDetections, sum(validMask(:)));
        fprintf(fid, '  Overall Accuracy: %.2f%%\n', accuracy);
        fprintf(fid, '  Average Confidence: %.2f%%\n', ...
                mean(parkingArea.confidenceMatrix(validMask)) * 100);
        
        % Confusion Matrix
        TP = sum(parkingArea.groundTruth(validMask) == 1 & ...
                parkingArea.detectedOccupancy(validMask) == 1);
        TN = sum(parkingArea.groundTruth(validMask) == 0 & ...
                parkingArea.detectedOccupancy(validMask) == 0);
        FP = sum(parkingArea.groundTruth(validMask) == 0 & ...
                parkingArea.detectedOccupancy(validMask) == 1);
        FN = sum(parkingArea.groundTruth(validMask) == 1 & ...
                parkingArea.detectedOccupancy(validMask) == 0);
        
        fprintf(fid, '\nConfusion Matrix:\n');
        fprintf(fid, '  True Positives: %d\n', TP);
        fprintf(fid, '  True Negatives: %d\n', TN);
        fprintf(fid, '  False Positives: %d\n', FP);
        fprintf(fid, '  False Negatives: %d\n', FN);
        
        if (TP + FP) > 0
            precision = TP / (TP + FP);
            fprintf(fid, '  Precision: %.2f%%\n', precision * 100);
        end
        
        if (TP + FN) > 0
            recall = TP / (TP + FN);
            fprintf(fid, '  Recall: %.2f%%\n', recall * 100);
        end
        
        if (TN + FP) > 0
            specificity = TN / (TN + FP);
            fprintf(fid, '  Specificity: %.2f%%\n', specificity * 100);
        end
    end
    
    %% Occupancy Summary
    fprintf(fid, '\n--- PARKING OCCUPANCY ---\n');
    trueOccupied = sum(parkingArea.groundTruth(:));
    fprintf(fid, 'Ground Truth:\n');
    fprintf(fid, '  Occupied Slots: %d (%.1f%%)\n', ...
            trueOccupied, (trueOccupied/parkingArea.numSlots)*100);
    fprintf(fid, '  Empty Slots: %d (%.1f%%)\n', ...
            parkingArea.numSlots - trueOccupied, ...
            ((parkingArea.numSlots - trueOccupied)/parkingArea.numSlots)*100);
    
    if sum(validMask(:)) > 0
        detectedOccupied = sum(parkingArea.detectedOccupancy(validMask) == 1);
        fprintf(fid, '\nDetected (scanned area):\n');
        fprintf(fid, '  Occupied Slots: %d (%.1f%%)\n', ...
                detectedOccupied, (detectedOccupied/sum(validMask(:)))*100);
        fprintf(fid, '  Empty Slots: %d (%.1f%%)\n', ...
                sum(validMask(:)) - detectedOccupied, ...
                ((sum(validMask(:)) - detectedOccupied)/sum(validMask(:)))*100);
    end
    
    %% Efficiency Metrics
    fprintf(fid, '\n--- EFFICIENCY METRICS ---\n');
    if numDetected > 0
        timePerSlot = detectionResults.totalFlightTime / numDetected;
        fprintf(fid, 'Average Time per Slot: %.2f seconds\n', timePerSlot);
    end
    
    areaSize = parkingArea.dimensions(1) * parkingArea.dimensions(2);
    fprintf(fid, 'Total Area: %.1f m²\n', areaSize);
    fprintf(fid, 'Coverage Rate: %.1f m²/minute\n', ...
            (areaSize * coveragePercent/100) / (detectionResults.totalFlightTime/60));
    
    %% Recommendations
    fprintf(fid, '\n--- RECOMMENDATIONS ---\n');
    
    % Calculate accuracy for recommendations
    if sum(validMask(:)) > 0
        correctDetections = sum(parkingArea.groundTruth(validMask) == ...
                               parkingArea.detectedOccupancy(validMask));
        accuracyPercent = (correctDetections / sum(validMask(:))) * 100;
        
        if accuracyPercent < 90
            fprintf(fid, '• Consider flying at lower altitude to improve detection accuracy\n');
        end
    end
    
    if coveragePercent < 95
        fprintf(fid, '• Optimize flight path to achieve better area coverage\n');
    end
    if detectionResults.finalBattery < 20
        fprintf(fid, '• Battery level critical - consider using higher capacity battery\n');
    elseif detectionResults.finalBattery > 60
        fprintf(fid, '• Battery usage efficient - mission can be extended if needed\n');
    end
    
    % Wind-related recommendations
    if isfield(detectionResults, 'pathAdjustments') && detectionResults.pathAdjustments > 10
        fprintf(fid, '• High wind drift detected - consider flying in calmer conditions\n');
    end
    
    % Dynamic planning recommendations
    if isfield(detectionResults, 'waypointsVisited')
        fprintf(fid, '• Adaptive planning visited %d waypoints for %.1f%% coverage\n', ...
                detectionResults.waypointsVisited, coveragePercent);
    end
    
    %% Footer
    fprintf(fid, '\n=====================================================\n');
    fprintf(fid, 'End of Report\n');
    fprintf(fid, '=====================================================\n');
    
    fclose(fid);
    
    fprintf('Report saved to: %s\n', reportFile);
    
    %% Save detection data to MAT file
    dataFile = fullfile(config.outputFolder, ...
                       sprintf('detection_data_%s.mat', timestamp));
    save(dataFile, 'detectionResults', 'parkingArea', 'config');
    fprintf('Detection data saved to: %s\n', dataFile);
end