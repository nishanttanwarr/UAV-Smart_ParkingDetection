function analyzeResults(detectionResults, parkingArea, config)
%% analyzeResults - Analyzes detection performance and generates statistics
% Input: detectionResults - detection results structure
%        parkingArea - parking area structure
%        config - configuration structure

    fprintf('\n========== MISSION ANALYSIS ==========\n');
    
    % Extract data
    groundTruth = parkingArea.groundTruth;
    detected = parkingArea.detectedOccupancy;
    confidence = parkingArea.confidenceMatrix;
    
    %% Detection Coverage
    numTotal = numel(groundTruth);
    numDetected = sum(~isnan(detected(:)));
    coveragePercent = (numDetected / numTotal) * 100;
    
    fprintf('\n--- Coverage Statistics ---\n');
    fprintf('Total parking slots: %d\n', numTotal);
    fprintf('Successfully scanned: %d (%.1f%%)\n', numDetected, coveragePercent);
    fprintf('Missed slots: %d (%.1f%%)\n', numTotal - numDetected, ...
            100 - coveragePercent);
    
    %% Accuracy Analysis (for detected slots)
    validMask = ~isnan(detected);
    if sum(validMask(:)) > 0
        correctDetections = sum(groundTruth(validMask) == detected(validMask));
        accuracy = (correctDetections / sum(validMask(:))) * 100;
        
        fprintf('\n--- Detection Accuracy ---\n');
        fprintf('Correct detections: %d/%d\n', correctDetections, sum(validMask(:)));
        fprintf('Overall accuracy: %.2f%%\n', accuracy);
        fprintf('Average confidence: %.2f%%\n', mean(confidence(validMask)) * 100);
        fprintf('Min confidence: %.2f%%\n', min(confidence(validMask)) * 100);
        fprintf('Max confidence: %.2f%%\n', max(confidence(validMask)) * 100);
        
        %% Confusion Matrix
        truePositives = sum(groundTruth(validMask) == 1 & detected(validMask) == 1);
        trueNegatives = sum(groundTruth(validMask) == 0 & detected(validMask) == 0);
        falsePositives = sum(groundTruth(validMask) == 0 & detected(validMask) == 1);
        falseNegatives = sum(groundTruth(validMask) == 1 & detected(validMask) == 0);
        
        fprintf('\n--- Confusion Matrix ---\n');
        fprintf('True Positives (Occupied detected as Occupied): %d\n', truePositives);
        fprintf('True Negatives (Empty detected as Empty): %d\n', trueNegatives);
        fprintf('False Positives (Empty detected as Occupied): %d\n', falsePositives);
        fprintf('False Negatives (Occupied detected as Empty): %d\n', falseNegatives);
        
        % Precision and Recall
        if (truePositives + falsePositives) > 0
            precision = truePositives / (truePositives + falsePositives);
            fprintf('\nPrecision: %.2f%%\n', precision * 100);
        end
        
        if (truePositives + falseNegatives) > 0
            recall = truePositives / (truePositives + falseNegatives);
            fprintf('Recall (Sensitivity): %.2f%%\n', recall * 100);
        end
        
        if (trueNegatives + falsePositives) > 0
            specificity = trueNegatives / (trueNegatives + falsePositives);
            fprintf('Specificity: %.2f%%\n', specificity * 100);
        end
    end
    
    %% Occupancy Statistics
    fprintf('\n--- Parking Occupancy ---\n');
    trueOccupied = sum(groundTruth(:));
    trueEmpty = numTotal - trueOccupied;
    fprintf('Ground Truth:\n');
    fprintf('  Occupied slots: %d (%.1f%%)\n', trueOccupied, ...
            (trueOccupied/numTotal)*100);
    fprintf('  Empty slots: %d (%.1f%%)\n', trueEmpty, ...
            (trueEmpty/numTotal)*100);
    
    if sum(validMask(:)) > 0
        detectedOccupied = sum(detected(validMask) == 1);
        detectedEmpty = sum(detected(validMask) == 0);
        fprintf('\nDetected (scanned area only):\n');
        fprintf('  Occupied slots: %d\n', detectedOccupied);
        fprintf('  Empty slots: %d\n', detectedEmpty);
    end
    
    %% Flight Statistics
    fprintf('\n--- Flight Performance ---\n');
    fprintf('Total flight time: %.1f seconds (%.1f minutes)\n', ...
            detectionResults.totalFlightTime, ...
            detectionResults.totalFlightTime/60);
    fprintf('Battery consumed: %.1f%%\n', ...
            100 - detectionResults.finalBattery);
    fprintf('Remaining battery: %.1f%%\n', detectionResults.finalBattery);
    
    % Calculate theoretical battery life
    if detectionResults.finalBattery > 0
        theoreticalTotalTime = detectionResults.totalFlightTime / ...
                              ((100 - detectionResults.finalBattery) / 100);
        fprintf('Estimated total flight capability: %.1f minutes\n', ...
                theoreticalTotalTime/60);
    end
    
    %% Efficiency Metrics
    fprintf('\n--- Efficiency Metrics ---\n');
    timePerSlot = detectionResults.totalFlightTime / numDetected;
    fprintf('Average time per slot: %.2f seconds\n', timePerSlot);
    
    areaSize = parkingArea.dimensions(1) * parkingArea.dimensions(2);
    fprintf('Parking area size: %.1f m²\n', areaSize);
    fprintf('Coverage rate: %.1f m²/min\n', ...
            (areaSize * coveragePercent/100) / (detectionResults.totalFlightTime/60));
    
    fprintf('\n======================================\n');
    
    %% Generate visualization plots
    if config.generatePlots
        generateAnalysisPlots(detectionResults, parkingArea, config);
    end
end

function generateAnalysisPlots(detectionResults, parkingArea, config)
    %% Create comprehensive analysis figure
    
    figure('Name', 'Detection Analysis', 'Position', [150, 150, 1200, 900]);
    
    % 1. Detection Accuracy Map
    subplot(2, 3, 1);
    validMask = ~isnan(parkingArea.detectedOccupancy);
    accuracyMap = NaN(size(parkingArea.groundTruth));
    accuracyMap(validMask) = (parkingArea.groundTruth(validMask) == ...
                              parkingArea.detectedOccupancy(validMask));
    imagesc(accuracyMap');
    colormap(gca, [1 0.3 0.3; 0.3 1 0.3; 0.8 0.8 0.8]);
    colorbar('Ticks', [0.17, 0.5, 0.83], 'TickLabels', {'Wrong', 'Correct', 'Not Scanned'});
    title('Detection Accuracy Map');
    xlabel('Row'); ylabel('Column');
    axis equal tight;
    
    % 2. Confidence Heatmap
    subplot(2, 3, 2);
    confidenceDisplay = parkingArea.confidenceMatrix';
    confidenceDisplay(~validMask') = NaN;
    imagesc(confidenceDisplay, 'AlphaData', ~isnan(confidenceDisplay));
    colormap(gca, 'hot');
    colorbar;
    title('Detection Confidence Heatmap');
    xlabel('Row'); ylabel('Column');
    axis equal tight;
    
    % 3. Comparison: Ground Truth vs Detected
    subplot(2, 3, 3);
    comparisonMatrix = zeros(size(parkingArea.groundTruth));
    comparisonMatrix(parkingArea.groundTruth == 0) = 1; % Empty = green
    comparisonMatrix(parkingArea.groundTruth == 1) = 2; % Occupied = red
    comparisonMatrix(validMask & parkingArea.detectedOccupancy ~= parkingArea.groundTruth) = 3; % Error = yellow
    imagesc(comparisonMatrix');
    colormap(gca, [0.3 0.9 0.3; 0.9 0.3 0.3; 1 1 0.3]);
    colorbar('Ticks', [1.33, 2, 2.67], 'TickLabels', {'Empty', 'Occupied', 'Misdetection'});
    title('Ground Truth with Errors Highlighted');
    xlabel('Row'); ylabel('Column');
    axis equal tight;
    
    % 4. Detection Statistics Bar Chart
    subplot(2, 3, 4);
    validMask = ~isnan(parkingArea.detectedOccupancy);
    stats = [sum(validMask(:)), ...
            sum(~validMask(:)), ...
            sum(parkingArea.groundTruth(validMask) == parkingArea.detectedOccupancy(validMask)), ...
            sum(parkingArea.groundTruth(validMask) ~= parkingArea.detectedOccupancy(validMask))];
    bar(stats);
    set(gca, 'XTickLabel', {'Detected', 'Missed', 'Correct', 'Wrong'});
    title('Detection Statistics');
    ylabel('Number of Slots');
    grid on;
    
    % 5. Confidence Distribution
    subplot(2, 3, 5);
    confidenceValues = parkingArea.confidenceMatrix(validMask);
    histogram(confidenceValues, 20, 'FaceColor', [0.3, 0.6, 0.9]);
    xlabel('Confidence Score');
    ylabel('Frequency');
    title('Detection Confidence Distribution');
    grid on;
    
    % 6. Flight Path with Detection Points
    subplot(2, 3, 6);
    hold on;
    % Draw parking area
    rectangle('Position', [0, 0, parkingArea.dimensions(1), parkingArea.dimensions(2)], ...
              'EdgeColor', 'k', 'LineWidth', 2);
    
    % Plot detection positions
    if ~isempty(detectionResults.positions)
        scatter(detectionResults.positions(:,1), ...
                detectionResults.positions(:,2), ...
                50, 'b', 'filled', 'MarkerFaceAlpha', 0.3);
    end
    
    title('Detection Positions');
    xlabel('X (m)'); ylabel('Y (m)');
    axis equal tight;
    grid on;
    
    % Save figure
    if config.saveResults
        saveas(gcf, fullfile(config.outputFolder, 'analysis_results.png'));
        fprintf('Analysis plots saved to: %s\n', config.outputFolder);
    end
end