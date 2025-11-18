//
//  ViewController.swift
//  EggTimer
//
//  Created by Angela Yu on 08/07/2019.
//  Copyright © 2019 The App Brewery. All rights reserved.
//

import UIKit
import AVFoundation

class ViewController: UIViewController {
    
    let eggTimes = ["Soft": 5, "Medium": 8, "Hard": 12]
    let eggColorHex = ["Soft": "#CB5423", "Medium": "#D4AB46", "Hard":"#DFD197"]
    var countdownTimer: Timer?
    var totalTime: TimeInterval = 0
    var timeRemaining: Int = 0
    var secondsPassed = 0
    var alarmPlayer: AVAudioPlayer?
    var tickPlayer: AVAudioPlayer?
    var resetWorkItem: DispatchWorkItem?
    
    

    @IBOutlet weak var cancelButtonOutlet: UIButton!
    @IBOutlet weak var progressBar: UIProgressView!
    @IBOutlet weak var progressFillWidthConstraint: NSLayoutConstraint!
    @IBOutlet weak var progressFillView: UIView!
    @IBOutlet weak var progressContainerView: UIView!
    @IBOutlet weak var textBox: UILabel!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // start empty
        progressFillWidthConstraint.constant = 0
        progressContainerView.layoutIfNeeded()
        
        // just for visuals
        progressBar.layer.cornerRadius = 2
        progressBar.clipsToBounds = true
        progressContainerView.layer.cornerRadius = 2
        progressFillView.layer.cornerRadius = 2
        progressContainerView.clipsToBounds = true
        progressFillView.clipsToBounds = true
    }
    
    @IBAction func cancelButton(_ sender: UIButton) {
        resetTimerStates()
        textBox.text = "How do you like your eggs?"
        UIView.animate(withDuration: 0.25) {
            sender.alpha = 0
        }
    }
    @IBAction func hardnessSelected(_ sender: UIButton) {
        
        resetTimerStates()
        UIView.animate(withDuration: 0.25) {
            self.cancelButtonOutlet.alpha = 1
        }
        
        
        if let hardness = sender.currentTitle,let minutes = eggTimes[hardness], let colorHex = eggColorHex[hardness] {
            
            configureUIwhenStarting(hardness: hardness, colorHex: colorHex)
            
            startTickingSound()
            
            totalTime = TimeInterval(minutes * 60) // treating values as minutes
            
            animateProgressFill(duration: totalTime)
            startCountDown(totalSeconds: minutes * 60)
            
        }
        
    }
    
    func configureUIwhenStarting(hardness: String, colorHex: String){
        // Set bar color from hex
        progressFillView.backgroundColor = UIColor(hex: colorHex)
        progressBar.progressTintColor = UIColor(hex: colorHex)
        
        self.textBox.text = hardness
    }
    
    func startCountDown(totalSeconds: Int){
        timeRemaining = totalSeconds
        secondsPassed = 0
        
        countdownTimer = Timer.scheduledTimer(
            withTimeInterval: 1,
            repeats: true,
            block: {
                [weak self] timer in
                guard let self = self else { return }
                
                self.timeRemaining -= 1
                //print("\(self.timeRemaining) seconds.")
                self.secondsPassed += 1
                self.progressBar.progress = Float(self.secondsPassed) / Float(totalSeconds)
                print(Float(self.secondsPassed) / Float(totalSeconds))
                
                if self.timeRemaining <= 0 {
                    
                    timer.invalidate()
                    self.countdownTimer = nil // marks as finished
                    self.textBox.text = "DONE!"
                    
                    self.stopTickingSound()
                    self.startAlarmSound()
                    self.scheduleUIReset()
                    
                }
                
            }
        )
    }
    
    func animateProgressFill(duration: TimeInterval){
        // Target width is full container width
        let targetWidth = progressContainerView.bounds.width
        
        // 🔥 smooth animation from 0 → full width
        UIView.animate(
            withDuration: duration,
            delay: 0,
            options: [.curveLinear],
            animations: { [weak self] in
                guard let self = self else { return }
                self.progressFillWidthConstraint.constant = targetWidth
                self.view.layoutIfNeeded()
            },
            completion: nil
        )
    }
    
    func scheduleUIReset(){
        resetWorkItem = DispatchWorkItem { [weak self] in
            self?.textBox.text = "How do you like your eggs?"
            self?.progressFillWidthConstraint.constant = 0
            self?.view.layoutIfNeeded()
            self?.progressBar.progress = 0.0
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 12, execute: resetWorkItem!)
    }
    
    func resetTimerStates(){
        // Stop old timer if button is tapped again
        countdownTimer?.invalidate()
        countdownTimer = nil
        
        progressBar.progress = 0.0
        secondsPassed = 0
        
        stopAlarmSound()
        stopTickingSound()
        
        // cancenling DispatchQueue
        resetWorkItem?.cancel()
        resetWorkItem = nil
        
        // Cancel any ongoing animations on the fill view (and container, to be safe)
        progressFillView.layer.removeAllAnimations()
        progressContainerView.layer.removeAllAnimations()
        
        // Reset bar to empty
        progressFillWidthConstraint.constant = 0
        view.layoutIfNeeded()
    }
    
    func startTickingSound(){
        // Start ticking sound
        if let tickUrl = Bundle.main.url(forResource: "ticks", withExtension: "mp3") {
            do {
                tickPlayer = try AVAudioPlayer(contentsOf: tickUrl)
                tickPlayer?.numberOfLoops = -1   // loop forever until we stop it
                tickPlayer?.play()
            } catch {
                print("Failed to start ticking sound: \(error)")
            }
        }
    }
    
    func startAlarmSound(){
        if let url = Bundle.main.url(forResource: "timerAlarm", withExtension: "mp3") {
            do {
                alarmPlayer = try AVAudioPlayer(contentsOf: url)
                alarmPlayer?.numberOfLoops = 3
                alarmPlayer?.play()
            } catch {
                print("Failed to play alarm sound: \(error)")
            }
        }
    }
    
    func stopTickingSound(){
        // cancelling audio
        if let player = tickPlayer, player.isPlaying {
            player.stop()
        }
    }
    func stopAlarmSound(){
        if let player = alarmPlayer, player.isPlaying {
            player.stop()
        }
    }
    
}


extension UIColor {
    convenience init?(hex: String) {
        var hexString = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Remove leading “#” if present
        if hexString.hasPrefix("#") {
            hexString.removeFirst()
        }
        
        // Must be exactly 6 characters: RRGGBB
        guard hexString.count == 6 else { return nil }
        
        let scanner = Scanner(string: hexString)
        var rgbValue: UInt64 = 0
        
        guard scanner.scanHexInt64(&rgbValue) else { return nil }
        
        let r = CGFloat((rgbValue & 0xFF0000) >> 16) / 255
        let g = CGFloat((rgbValue & 0x00FF00) >> 8) / 255
        let b = CGFloat(rgbValue & 0x0000FF) / 255
        
        self.init(red: r, green: g, blue: b, alpha: 1.0)
    }
}

