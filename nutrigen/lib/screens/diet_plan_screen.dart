// import 'package:flutter/material.dart';

// class DietPlanScreen extends StatelessWidget {
//   const DietPlanScreen({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         centerTitle: true,
//         title: const Text(
//           "Nutrigen AI Plan",
//           style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
//         ),
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back_ios, color: Colors.black, size: 20),
//           onPressed: () => Navigator.pop(context),
//         ),
//       ),
//       body: SingleChildScrollView(
//         child: Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 20.0),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               const SizedBox(height: 10),
//               _buildHeaderCard(),
//               const SizedBox(height: 30),
//               const Text(
//                 "Daily Meal Schedule",
//                 style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
//               ),
//               const SizedBox(height: 15),

//               // --- MEAL LIST ---
//               _buildDetailedMeal(
//                 "Breakfast", 
//                 "08:00 AM", 
//                 "450 kcal", 
//                 "• 3 Egg Whites + 1 Whole Egg\n• 50g Oats with Water/Milk\n• 1 small Apple",
//                 Icons.wb_twilight,
//                 Colors.orange.shade50
//               ),
//               _buildDetailedMeal(
//                 "Lunch", 
//                 "01:30 PM", 
//                 "600 kcal", 
//                 "• 150g Grilled Chicken Breast\n• 100g Brown Rice\n• Large Green Salad (No Mayo)",
//                 Icons.wb_sunny_outlined,
//                 Colors.blue.shade50
//               ),
//               _buildDetailedMeal(
//                 "Snack", 
//                 "04:30 PM", 
//                 "200 kcal", 
//                 "• 15g Almonds (approx. 12 nuts)\n• 1 cup Green Tea (Unsweetened)",
//                 Icons.apple_outlined,
//                 Colors.green.shade50
//               ),
//               _buildDetailedMeal(
//                 "Dinner", 
//                 "08:00 PM", 
//                 "400 kcal", 
//                 "• 150g White Fish or Tuna\n• 200g Steamed Broccoli & Carrots\n• 1 tsp Olive Oil",
//                 Icons.nights_stay_outlined,
//                 Colors.purple.shade50
//               ),

//               const SizedBox(height: 40),
              
//               // --- FINISH BUTTON ---
//               SizedBox(
//                 width: double.infinity,
//                 height: 55,
//                 child: ElevatedButton(
//                   onPressed: () {},
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: Colors.black,
//                     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//                   ),
//                   child: const Text("Set as Active Plan", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
//                 ),
//               ),
//               const SizedBox(height: 30),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   // --- UI HELPER: TOP SUMMARY CARD ---
//   Widget _buildHeaderCard() {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         color: Colors.black,
//         borderRadius: BorderRadius.circular(20),
//       ),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceAround,
//         children: [
//           _buildStat("Calories", "1,650"),
//           _buildStat("Protein", "140g"),
//           _buildStat("Carbs", "120g"),
//           _buildStat("Fats", "50g"),
//         ],
//       ),
//     );
//   }

//   Widget _buildStat(String label, String value) {
//     return Column(
//       children: [
//         Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
//         Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
//       ],
//     );
//   }

//   // --- UI HELPER: DETAILED MEAL CARD ---
//   Widget _buildDetailedMeal(String title, String time, String kcal, String items, IconData icon, Color bgColor) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 20),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(15),
//         border: Border.all(color: Colors.grey.shade200),
//       ),
//       child: Column(
//         children: [
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
//             decoration: BoxDecoration(
//               color: bgColor,
//               borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
//             ),
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 Row(
//                   children: [
//                     Icon(icon, size: 18, color: Colors.black87),
//                     const SizedBox(width: 8),
//                     Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
//                   ],
//                 ),
//                 Text(time, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
//               ],
//             ),
//           ),
//           Padding(
//             padding: const EdgeInsets.all(15),
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Expanded(
//                   child: Text(
//                     items, 
//                     style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.5)
//                   ),
//                 ),
//                 Container(
//                   padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                   decoration: BoxDecoration(
//                     color: Colors.black12,
//                     borderRadius: BorderRadius.circular(5),
//                   ),
//                   child: Text(kcal, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }






// import 'package:flutter/material.dart';

// class DietPlanScreen extends StatelessWidget {
//   const DietPlanScreen({super.key});

//   // --- DETAILED NUTRITION BREAKDOWN POPUP ---
//   void _showMealBreakdown(BuildContext context, String mealName, List<Map<String, dynamic>> elements) {
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       backgroundColor: Colors.transparent,
//       builder: (context) {
//         return Container(
//           padding: const EdgeInsets.all(25),
//           decoration: const BoxDecoration(
//             color: Colors.white,
//             borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
//           ),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               // Pull Handle
//               Center(
//                 child: Container(
//                   width: 40,
//                   height: 4,
//                   decoration: BoxDecoration(
//                     color: Colors.grey[300],
//                     borderRadius: BorderRadius.circular(10),
//                   ),
//                 ),
//               ),
//               const SizedBox(height: 25),
//               Text(
//                 "$mealName Analysis",
//                 style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
//               ),
//               const Text(
//                 "Full nutritional facts per ingredient",
//                 style: TextStyle(color: Colors.grey, fontSize: 13),
//               ),
//               const SizedBox(height: 20),
              
//               // Ingredient List with Full Macros
//               Flexible(
//                 child: SingleChildScrollView(
//                   child: Column(
//                     children: elements.map((item) => _buildIngredientRow(item)).toList(),
//                   ),
//                 ),
//               ),

//               const SizedBox(height: 25),
//               SizedBox(
//                 width: double.infinity,
//                 height: 55,
//                 child: ElevatedButton(
//                   onPressed: () => Navigator.pop(context),
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: Colors.black,
//                     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//                   ),
//                   child: const Text("Close", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
//                 ),
//               ),
//               const SizedBox(height: 10),
//             ],
//           ),
//         );
//       },
//     );
//   }

//   // --- HELPER: INDIVIDUAL INGREDIENT ROW ---
//   Widget _buildIngredientRow(Map<String, dynamic> item) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       padding: const EdgeInsets.all(15),
//       decoration: BoxDecoration(
//         color: Colors.grey[50],
//         borderRadius: BorderRadius.circular(15),
//         border: Border.all(color: Colors.grey[200]!),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
//               Text("${item['kcal']} kcal", style: const TextStyle(fontWeight: FontWeight.bold)),
//             ],
//           ),
//           const SizedBox(height: 12),
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               _macroSmall("Prot", item['p'], Colors.blue),
//               _macroSmall("Carb", item['c'], Colors.orange),
//               _macroSmall("Fat", item['f'], Colors.red),
//               _macroSmall("Fiber", item['fib'], Colors.green),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _macroSmall(String label, String value, Color color) {
//     return Column(
//       children: [
//         Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
//         Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
//       ],
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         centerTitle: true,
//         title: const Text(
//           "Nutrigen AI Plan",
//           style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
//         ),
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back_ios, color: Colors.black, size: 20),
//           onPressed: () => Navigator.pop(context),
//         ),
//       ),
//       body: SingleChildScrollView(
//         child: Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 20.0),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               const SizedBox(height: 10),
//               const Text(
//                 "Daily Meal Schedule",
//                 style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
//               ),
//               const SizedBox(height: 15),

//               _buildDetailedMeal(
//                 context, "Breakfast", "08:00 AM", 
//                 "• 3 Egg Whites + 1 Whole Egg\n• 50g Oats with Water/Milk\n• 1 small Apple",
//                 Icons.wb_twilight, Colors.orange.shade50,
//                 [
//                   {"name": "3 Egg Whites", "kcal": "51", "p": "11g", "c": "1g", "f": "0g", "fib": "0g"},
//                   {"name": "1 Whole Egg", "kcal": "78", "p": "6g", "c": "0.6g", "f": "5g", "fib": "0g"},
//                   {"name": "50g Rolled Oats", "kcal": "190", "p": "7g", "c": "32g", "f": "3g", "fib": "5g"},
//                   {"name": "1 Small Apple", "kcal": "77", "p": "0.5g", "c": "20g", "f": "0.3g", "fib": "4g"},
//                 ]
//               ),
//               _buildDetailedMeal(
//                 context, "Lunch", "01:30 PM", 
//                 "• 150g Grilled Chicken Breast\n• 100g Brown Rice\n• Large Green Salad",
//                 Icons.wb_sunny_outlined, Colors.blue.shade50,
//                 [
//                   {"name": "Chicken Breast", "kcal": "247", "p": "46g", "c": "0g", "f": "5g", "fib": "0g"},
//                   {"name": "Brown Rice", "kcal": "111", "p": "2.6g", "c": "23g", "f": "0.9g", "fib": "1.8g"},
//                   {"name": "Large Green Salad", "kcal": "30", "p": "2g", "c": "6g", "f": "0g", "fib": "3g"},
//                 ]
//               ),
//               _buildDetailedMeal(
//                 context, "Snack", "04:30 PM", 
//                 "• 15g Almonds\n• 1 cup Green Tea",
//                 Icons.apple_outlined, Colors.green.shade50,
//                 [
//                   {"name": "Raw Almonds", "kcal": "86", "p": "3g", "c": "3g", "f": "7g", "fib": "2g"},
//                   {"name": "Green Tea", "kcal": "2", "p": "0g", "c": "0g", "f": "0g", "fib": "0g"},
//                 ]
//               ),
//               _buildDetailedMeal(
//                 context, "Dinner", "08:00 PM", 
//                 "• 150g White Fish\n• 200g Steamed Broccoli",
//                 Icons.nights_stay_outlined, Colors.purple.shade50,
//                 [
//                   {"name": "White Fish", "kcal": "135", "p": "30g", "c": "0g", "f": "1.5g", "fib": "0g"},
//                   {"name": "Steamed Broccoli", "kcal": "68", "p": "5g", "c": "14g", "f": "0.6g", "fib": "5g"},
//                 ]
//               ),

//               const SizedBox(height: 30),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildDetailedMeal(BuildContext context, String title, String time, String items, IconData icon, Color bgColor, List<Map<String, dynamic>> details) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 20),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(15),
//         border: Border.all(color: Colors.grey.shade200),
//       ),
//       child: Column(
//         children: [
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
//             decoration: BoxDecoration(
//               color: bgColor,
//               borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
//             ),
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 Row(
//                   children: [
//                     Icon(icon, size: 18, color: Colors.black87),
//                     const SizedBox(width: 8),
//                     Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
//                   ],
//                 ),
//                 Text(time, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
//               ],
//             ),
//           ),
//           Padding(
//             padding: const EdgeInsets.all(15),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(items, style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.5)),
//                 const SizedBox(height: 15),
//                 SizedBox(
//                   width: double.infinity,
//                   child: TextButton(
//                     onPressed: () => _showMealBreakdown(context, title, details),
//                     style: TextButton.styleFrom(
//                       backgroundColor: Colors.black.withOpacity(0.05),
//                       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//                     ),
//                     child: const Text(
//                       "Meal Breakdown", 
//                       style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }



import 'package:flutter/material.dart';

class DietPlanScreen extends StatelessWidget {
  const DietPlanScreen({super.key});

  // --- DETAILED NUTRITION BREAKDOWN POPUP ---
  void _showMealBreakdown(BuildContext context, String mealName, List<Map<String, dynamic>> elements) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(25),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pull Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.grey[300],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 25),
              Text(
                "$mealName Analysis",
                style: TextStyle(
                  fontSize: 22, 
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const Text(
                "Full nutritional facts per ingredient",
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(height: 20),
              
              // Ingredient List
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: elements.map((item) => _buildIngredientRow(item, isDark)).toList(),
                  ),
                ),
              ),

              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? Colors.white : Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    "Close", 
                    style: TextStyle(
                      color: isDark ? Colors.black : Colors.white, 
                      fontWeight: FontWeight.bold
                    )
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  // --- HELPER: INDIVIDUAL INGREDIENT ROW ---
  Widget _buildIngredientRow(Map<String, dynamic> item, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.03) : Colors.grey[50],
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                item['name'], 
                style: TextStyle(
                  fontWeight: FontWeight.bold, 
                  fontSize: 15,
                  color: isDark ? Colors.white : Colors.black,
                )
              ),
              Text(
                "${item['kcal']} kcal", 
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white70 : Colors.black,
                )
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _macroSmall("Prot", item['p'], Colors.blue),
              _macroSmall("Carb", item['c'], Colors.orange),
              _macroSmall("Fat", item['f'], Colors.red),
              _macroSmall("Fiber", item['fib'], Colors.green),
            ],
          ),
        ],
      ),
    );
  }

  Widget _macroSmall(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "Nutrigen AI Plan",
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black, 
            fontWeight: FontWeight.bold
          ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios, 
            color: isDark ? Colors.white : Colors.black, 
            size: 20
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              Text(
                "Daily Meal Schedule",
                style: TextStyle(
                  fontSize: 20, 
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 15),

              _buildDetailedMeal(
                context, "Breakfast", "08:00 AM", 
                "• 3 Egg Whites + 1 Whole Egg\n• 50g Oats with Water/Milk\n• 1 small Apple",
                Icons.wb_twilight, 
                isDark ? Colors.orange.withOpacity(0.1) : Colors.orange.shade50,
                [
                  {"name": "3 Egg Whites", "kcal": "51", "p": "11g", "c": "1g", "f": "0g", "fib": "0g"},
                  {"name": "1 Whole Egg", "kcal": "78", "p": "6g", "c": "0.6g", "f": "5g", "fib": "0g"},
                  {"name": "50g Rolled Oats", "kcal": "190", "p": "7g", "c": "32g", "f": "3g", "fib": "5g"},
                  {"name": "1 Small Apple", "kcal": "77", "p": "0.5g", "c": "20g", "f": "0.3g", "fib": "4g"},
                ],
                isDark
              ),
              _buildDetailedMeal(
                context, "Lunch", "01:30 PM", 
                "• 150g Grilled Chicken Breast\n• 100g Brown Rice\n• Large Green Salad",
                Icons.wb_sunny_outlined, 
                isDark ? Colors.blue.withOpacity(0.1) : Colors.blue.shade50,
                [
                  {"name": "Chicken Breast", "kcal": "247", "p": "46g", "c": "0g", "f": "5g", "fib": "0g"},
                  {"name": "Brown Rice", "kcal": "111", "p": "2.6g", "c": "23g", "f": "0.9g", "fib": "1.8g"},
                  {"name": "Large Green Salad", "kcal": "30", "p": "2g", "c": "6g", "f": "0g", "fib": "3g"},
                ],
                isDark
              ),
              _buildDetailedMeal(
                context, "Snack", "04:30 PM", 
                "• 15g Almonds\n• 1 cup Green Tea",
                Icons.apple_outlined, 
                isDark ? Colors.green.withOpacity(0.1) : Colors.green.shade50,
                [
                  {"name": "Raw Almonds", "kcal": "86", "p": "3g", "c": "3g", "f": "7g", "fib": "2g"},
                  {"name": "Green Tea", "kcal": "2", "p": "0g", "c": "0g", "f": "0g", "fib": "0g"},
                ],
                isDark
              ),
              _buildDetailedMeal(
                context, "Dinner", "08:00 PM", 
                "• 150g White Fish\n• 200g Steamed Broccoli",
                Icons.nights_stay_outlined, 
                isDark ? Colors.purple.withOpacity(0.1) : Colors.purple.shade50,
                [
                  {"name": "White Fish", "kcal": "135", "p": "30g", "c": "0g", "f": "1.5g", "fib": "0g"},
                  {"name": "Steamed Broccoli", "kcal": "68", "p": "5g", "c": "14g", "f": "0.6g", "fib": "5g"},
                ],
                isDark
              ),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailedMeal(BuildContext context, String title, String time, String items, IconData icon, Color bgColor, List<Map<String, dynamic>> details, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 18, color: isDark ? Colors.white70 : Colors.black87),
                    const SizedBox(width: 8),
                    Text(
                      title, 
                      style: TextStyle(
                        fontWeight: FontWeight.bold, 
                        fontSize: 16,
                        color: isDark ? Colors.white : Colors.black87,
                      )
                    ),
                  ],
                ),
                Text(
                  time, 
                  style: TextStyle(
                    fontSize: 12, 
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white60 : Colors.black87,
                  )
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  items, 
                  style: TextStyle(
                    fontSize: 14, 
                    color: isDark ? Colors.white70 : Colors.black87, 
                    height: 1.5
                  )
                ),
                const SizedBox(height: 15),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => _showMealBreakdown(context, title, details),
                    style: TextButton.styleFrom(
                      backgroundColor: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(
                      "Meal Breakdown", 
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black, 
                        fontWeight: FontWeight.bold
                      )
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}