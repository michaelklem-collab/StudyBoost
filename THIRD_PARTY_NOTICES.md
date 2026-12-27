# Third-party notices

- **Body outlines** in `apps/web/src/body/paths.json` come from react-native-body-highlighter, used under the MIT licence below.
- **Food data** in `packages/core/src/foods/common.json` and `apps/web/public/data/foods.json` comes from USDA FoodData Central (public domain), by way of the MIT-licensed `pyfooda` package.
- **Barcode products** come from Open Food Facts, available under the Open Database License. The app credits it where products are shown.
- **Dish recogniser** in `apps/web/public/data/dishes.bin` holds the weights of Google's AIY food classifier (food_V1, MobileNet), repacked for `apps/web/src/lib/dish-net.ts`. The copy came from the MIT-licensed `suryapamungkas/food-lens` project. Google is understood to publish the model under the Apache License 2.0, but its own page could not be opened when this was added, so check it before selling anything built on this.
- **Body tracker** in `apps/web/public/pose/pose.task` is Google's MediaPipe Pose Landmarker (lite), and its engine is the `@mediapipe/tasks-vision` package. Both are under the Apache License 2.0, copied in `node_modules/@mediapipe/tasks-vision/LICENSE`. Changed here: the build removes the part that sends usage figures to Google (see `apps/web/vite.config.ts`).
- **Street maps** are loaded from OpenStreetMap once someone turns them on. Map data © OpenStreetMap contributors, available under the Open Database License. The map credits them.
- **Mona Sans** is used under the SIL Open Font License 1.1.
- **Capacitor** and its plugins, which run the iPhone and Android apps, are used under the MIT and ISC licences.
- Other packages keep their own licences, found in `node_modules`.

## react-native-body-highlighter

MIT License. Copyright (c) 2022 ELABBASSI Hicham

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
