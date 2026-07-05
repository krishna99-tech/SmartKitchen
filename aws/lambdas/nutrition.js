const NUTRITION_DB = {
    'Salt': { sodiumMg: 387.58, calories: 0, sugarGrams: 0, fatGrams: 0 },
    'Sugar': { sodiumMg: 0, calories: 3.87, sugarGrams: 1, fatGrams: 0 },
    'Oil': { sodiumMg: 0, calories: 8.84, sugarGrams: 0, fatGrams: 1 },
    'Coffee': { sodiumMg: 0.02, calories: 0.01, sugarGrams: 0, fatGrams: 0 },
    'Flour': { sodiumMg: 0.02, calories: 3.64, sugarGrams: 0.03, fatGrams: 0.01 }
};

function getNutrition(material, grams) {
    const data = NUTRITION_DB[material] || { sodiumMg: 0, calories: 0, sugarGrams: 0, fatGrams: 0 };
    return {
        calories: Math.round(data.calories * grams * 10) / 10,
        sodiumMg: Math.round(data.sodiumMg * grams * 10) / 10,
        sugarGrams: Math.round(data.sugarGrams * grams * 10) / 10,
        fatGrams: Math.round(data.fatGrams * grams * 10) / 10
    };
}

module.exports = {
    NUTRITION_DB,
    getNutrition
};
