# Pose Estimation

![screenshot](screenshot.png)

## About
Use the LiDAR sensor on Pro iPhones and iPads to estimate the pose object of an obeject within the center of the screen using eigendecomposition to find the major axis, and use the advanced fiducial marker detection to set the world origin. If you like this app or found it useful, I would appreciate if you starred it or even shared it with your friends. I will continue to update this repository as I fine tune both algorithms.

## Usage
Position your object within the transparent gray box in the center of the screen. Assuming the object is above the `xz` plane of the world origin, with a little bit of tolerance, its major axis will be calculated and displayed in orange. Yellow spheres will appear, indicating the proximity of points all in space used to make the calculation, where the larger the sphere, the closer that point is. The numbers in the top-left corner show the average distance and location of all points. The app also displays how many of the total possible points are present and requires a predefined threshold of valid points that have also been filtered for outliers before estimating the pose. The orientation of the major axis is displayed as a rotation in degrees below that. To set the world origin (and above what y-level to estimate object pose), point your device at a `6x6_1000-0` ArUco marker. It will show a tiny triaxes for 30 frames to record the marker's average location for increased accuracy. At that point, the world origin will move to the marker, assuming all checks have passed. The marker should snap to a plane if there is one near the marker and should also always remain upright. The app works in both portrait and landscape.

## Installation
1. Clone this repository or download it as a zip folder and uncompress it.
2. Open up the `.xcodeproj` file, which should automatically launch Xcode.
3. You might need to change the signing of the app from the current one.
4. Click the `Run` button near the top left of Xcode to build and install.

#### Prerequisites
Hopefully this goes without saying, but you need Xcode, which is only available on Macs.

#### Notes
Connect a physical device to run this app; the Xcode simulator won't work. <br>
The device must be either an iPhone or iPad running iOS 17.0 or newer. <br>
It must also be a Pro device because this app requires a LiDAR sensor. <br>

## SDKs
* [ARKit](https://developer.apple.com/documentation/arkit/) - Integrate hardware sensing features to produce augmented reality apps and games.
* [SceneKit](https://developer.apple.com/documentation/scenekit/) - Create 3D games and add 3D content to apps using high-level scene descriptions.
* [UIKit](https://developer.apple.com/documentation/uikit/) - Construct and manage a graphical, event-driven user interface for your iOS, iPadOS, or tvOS app.
* [Accelerate](https://developer.apple.com/documentation/accelerate) - Make large-scale mathematical computations and image calculations.
* [Swift](https://developer.apple.com/swift/) - A powerful and intuitive programming language for all Apple platforms.

## Bugs
If you find one, feel free to open up a new issue or even better, create a pull request fixing it. 

#### Known
- [ ] If the marker is not flat or near-flat, the world origin may be rotated incorrectly.
- [ ] If all of the points are present, the app might start to lag, even with a throttler.

## Contributors
Sachin Agrawal: I'm a self-taught programmer who knows many languages and I'm into app, game, and web development. For more information, check out my website or Github profile. If you would like to contact me, my email is [github@sachin.email](mailto:github@sachin.email).

## License
This package is licensed under the [MIT License](LICENSE.txt).
