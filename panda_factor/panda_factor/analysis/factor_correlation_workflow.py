import numpy as np
import pandas as pd
import warnings
import logging
from typing import List, Dict, Optional, Tuple
from loguru import logger
from panda_common.handlers.database_handler import DatabaseHandler
from panda_common.config import config
from panda_common.handlers.log_handler import get_factor_logger
from panda_factor.analysis.factor_func import ext_out_3std_list, z_score
import panda_data


def factor_correlation_workflow(
    df_factor: pd.DataFrame, 
    factor_list: Optional[List[str]] = None,
    correlation_method: str = 'pearson',
    min_periods: int = 30,
    output_format: str = 'matrix'
) -> Dict:
    """
    因子相关性分析工作流程
    
    参数:
    - df_factor: 包含因子数据的DataFrame，必须包含['symbol', 'date']索引
    - factor_list: 需要分析相关性的因子列表，如果为None则使用所有因子列
    - correlation_method: 相关性计算方法，支持'pearson', 'spearman', 'kendall'
    - min_periods: 计算相关性所需的最小数据周期数
    - output_format: 输出格式，'matrix'返回相关性矩阵，'pairs'返回因子对相关性
    
    返回:
    - Dict: 包含相关性分析结果的字典
    """
    warnings.filterwarnings("ignore")
    
    try:
        logger.info("====== 开始因子相关性分析 ======")
        
        # 初始化数据库处理器
        _db_handler = DatabaseHandler(config)
        
        # 如果没有指定因子列表，则使用所有因子列
        if factor_list is None:
            factor_list = [col for col in df_factor.columns if col not in ['symbol', 'date']]
        
        logger.info(f"分析因子列表: {factor_list}")
        logger.info(f"数据时间范围: {df_factor['date'].min()} 到 {df_factor['date'].max()}")
        logger.info(f"股票数量: {df_factor['symbol'].nunique()}")
        
        # 1. 数据清洗和预处理
        logger.info("1. 开始数据清洗和预处理")
        df_factor_cleaned = clean_factor_data(df_factor, factor_list)
        
        # 2. 计算因子相关性
        logger.info("2. 开始计算因子相关性")
        correlation_results = calculate_factor_correlations(
            df_factor_cleaned, 
            factor_list, 
            correlation_method, 
            min_periods
        )
        
        # 3. 生成相关性统计信息
        logger.info("3. 生成相关性统计信息")
        correlation_stats = generate_correlation_statistics(correlation_results, factor_list)
        
        # 4. 识别高相关性因子对
        logger.info("4. 识别高相关性因子对")
        high_corr_pairs = identify_high_correlation_pairs(
            correlation_results, 
            threshold=0.8
        )
        
        # 5. 生成相关性热力图数据
        logger.info("5. 生成相关性热力图数据")
        heatmap_data = generate_correlation_heatmap_data(correlation_results, factor_list)
        
        # 6. 计算因子稳定性指标
        logger.info("6. 计算因子稳定性指标")
        stability_metrics = calculate_factor_stability(df_factor_cleaned, factor_list)
        
        # 整理结果
        results = {
            'correlation_matrix': correlation_results,
            'correlation_statistics': correlation_stats,
            'high_correlation_pairs': high_corr_pairs,
            'heatmap_data': heatmap_data,
            'stability_metrics': stability_metrics,
            'analysis_parameters': {
                'correlation_method': correlation_method,
                'min_periods': min_periods,
                'factor_count': len(factor_list),
                'date_range': {
                    'start': df_factor['date'].min(),
                    'end': df_factor['date'].max()
                }
            }
        }
        
        logger.info("====== 因子相关性分析完成 ======")
        return results
        
    except Exception as e:
        error_msg = f"因子相关性分析失败: {str(e)}"
        logger.error(error_msg)
        raise


def clean_factor_data(df_factor: pd.DataFrame, factor_list: List[str]) -> pd.DataFrame:
    """
    清洗因子数据
    
    参数:
    - df_factor: 原始因子数据
    - factor_list: 因子列表
    
    返回:
    - 清洗后的因子数据
    """
    try:
        df_cleaned = df_factor.copy()
        
        # 3-sigma异常值处理
        logger.info("应用3-sigma异常值处理")
        df_cleaned = df_cleaned.groupby('date', group_keys=False).apply(
            lambda x: ext_out_3std_list(x, factor_list)
        )
        
        # Z-score标准化
        logger.info("应用Z-score标准化")
        df_cleaned = df_cleaned.groupby('date', group_keys=False).apply(
            lambda x: z_score(x, factor_list)
        )
        
        # 移除包含NaN的行
        df_cleaned = df_cleaned.dropna(subset=factor_list)
        
        logger.info(f"数据清洗完成，剩余数据行数: {len(df_cleaned)}")
        return df_cleaned
        
    except Exception as e:
        logger.error(f"数据清洗失败: {str(e)}")
        raise


def calculate_factor_correlations(
    df_factor: pd.DataFrame, 
    factor_list: List[str], 
    method: str = 'pearson',
    min_periods: int = 30
) -> pd.DataFrame:
    """
    计算因子间相关性
    
    参数:
    - df_factor: 清洗后的因子数据
    - factor_list: 因子列表
    - method: 相关性计算方法
    - min_periods: 最小数据周期数
    
    返回:
    - 相关性矩阵
    """
    try:
        # 确保数据按日期和股票排序
        df_sorted = df_factor.sort_values(['date', 'symbol']).reset_index(drop=True)
        
        # 计算相关性矩阵
        correlation_matrix = df_sorted[factor_list].corr(
            method=method, 
            min_periods=min_periods
        )
        
        # 将对角线设为1（自身相关性）
        np.fill_diagonal(correlation_matrix.values, 1.0)
        
        logger.info(f"相关性矩阵计算完成，维度: {correlation_matrix.shape}")
        return correlation_matrix
        
    except Exception as e:
        logger.error(f"相关性计算失败: {str(e)}")
        raise


def generate_correlation_statistics(
    correlation_matrix: pd.DataFrame, 
    factor_list: List[str]
) -> Dict:
    """
    生成相关性统计信息
    
    参数:
    - correlation_matrix: 相关性矩阵
    - factor_list: 因子列表
    
    返回:
    - 统计信息字典
    """
    try:
        # 提取上三角矩阵（排除对角线）
        upper_triangle = correlation_matrix.where(
            np.triu(np.ones(correlation_matrix.shape), k=1).astype(bool)
        )
        
        # 计算统计量
        corr_values = upper_triangle.values.flatten()
        corr_values = corr_values[~np.isnan(corr_values)]
        
        stats = {
            'total_correlations': len(corr_values),
            'mean_correlation': float(np.mean(corr_values)),
            'median_correlation': float(np.median(corr_values)),
            'std_correlation': float(np.std(corr_values)),
            'min_correlation': float(np.min(corr_values)),
            'max_correlation': float(np.max(corr_values)),
            'high_correlation_count': int(np.sum(np.abs(corr_values) > 0.8)),
            'moderate_correlation_count': int(np.sum((np.abs(corr_values) > 0.5) & (np.abs(corr_values) <= 0.8))),
            'low_correlation_count': int(np.sum(np.abs(corr_values) <= 0.5))
        }
        
        logger.info("相关性统计信息生成完成")
        return stats
        
    except Exception as e:
        logger.error(f"统计信息生成失败: {str(e)}")
        raise


def identify_high_correlation_pairs(
    correlation_matrix: pd.DataFrame, 
    threshold: float = 0.8
) -> List[Dict]:
    """
    识别高相关性因子对
    
    参数:
    - correlation_matrix: 相关性矩阵
    - threshold: 高相关性阈值
    
    返回:
    - 高相关性因子对列表
    """
    try:
        high_corr_pairs = []
        
        # 遍历相关性矩阵的上三角部分
        for i in range(len(correlation_matrix.columns)):
            for j in range(i + 1, len(correlation_matrix.columns)):
                factor1 = correlation_matrix.columns[i]
                factor2 = correlation_matrix.columns[j]
                correlation = correlation_matrix.iloc[i, j]
                
                if abs(correlation) >= threshold:
                    high_corr_pairs.append({
                        'factor1': factor1,
                        'factor2': factor2,
                        'correlation': float(correlation),
                        'strength': 'strong' if abs(correlation) >= 0.9 else 'moderate'
                    })
        
        # 按相关性绝对值排序
        high_corr_pairs.sort(key=lambda x: abs(x['correlation']), reverse=True)
        
        logger.info(f"识别到 {len(high_corr_pairs)} 对高相关性因子")
        return high_corr_pairs
        
    except Exception as e:
        logger.error(f"高相关性因子对识别失败: {str(e)}")
        raise


def generate_correlation_heatmap_data(
    correlation_matrix: pd.DataFrame, 
    factor_list: List[str]
) -> Dict:
    """
    生成相关性热力图数据
    
    参数:
    - correlation_matrix: 相关性矩阵
    - factor_list: 因子列表
    
    返回:
    - 热力图数据字典
    """
    try:
        # 准备热力图数据
        heatmap_data = {
            'x_labels': factor_list,
            'y_labels': factor_list,
            'z_values': correlation_matrix.values.tolist(),
            'colorscale': 'RdBu',  # 红蓝配色，红色表示正相关，蓝色表示负相关
            'zmid': 0,  # 中间值设为0
            'zmin': -1,  # 最小值
            'zmax': 1   # 最大值
        }
        
        logger.info("相关性热力图数据生成完成")
        return heatmap_data
        
    except Exception as e:
        logger.error(f"热力图数据生成失败: {str(e)}")
        raise


def calculate_factor_stability(
    df_factor: pd.DataFrame, 
    factor_list: List[str]
) -> Dict:
    """
    计算因子稳定性指标
    
    参数:
    - df_factor: 清洗后的因子数据
    - factor_list: 因子列表
    
    返回:
    - 稳定性指标字典
    """
    try:
        stability_metrics = {}
        
        for factor in factor_list:
            # 按日期分组计算稳定性指标
            daily_stats = df_factor.groupby('date')[factor].agg(['mean', 'std', 'count'])
            
            # 计算变异系数（标准差/均值）
            daily_stats['cv'] = daily_stats['std'] / daily_stats['mean'].abs()
            
            # 计算稳定性指标
            stability_metrics[factor] = {
                'mean_std': float(daily_stats['std'].mean()),
                'mean_cv': float(daily_stats['cv'].mean()),
                'std_std': float(daily_stats['std'].std()),
                'data_completeness': float(daily_stats['count'].mean() / df_factor['symbol'].nunique()),
                'temporal_consistency': float(1 - daily_stats['cv'].std() / daily_stats['cv'].mean())
            }
        
        logger.info("因子稳定性指标计算完成")
        return stability_metrics
        
    except Exception as e:
        logger.error(f"稳定性指标计算失败: {str(e)}")
        raise


def factor_correlation_analysis_by_period(
    df_factor: pd.DataFrame,
    factor_list: List[str],
    period: str = 'monthly',
    correlation_method: str = 'pearson'
) -> Dict:
    """
    按时间段分析因子相关性
    
    参数:
    - df_factor: 因子数据
    - factor_list: 因子列表
    - period: 时间段，支持'monthly', 'quarterly', 'yearly'
    - correlation_method: 相关性计算方法
    
    返回:
    - 分时段相关性分析结果
    """
    try:
        logger.info(f"开始按{period}分析因子相关性")
        
        # 转换日期格式
        df_factor['date'] = pd.to_datetime(df_factor['date'])
        
        # 添加时间段标识
        if period == 'monthly':
            df_factor['period'] = df_factor['date'].dt.to_period('M')
        elif period == 'quarterly':
            df_factor['period'] = df_factor['date'].dt.to_period('Q')
        elif period == 'yearly':
            df_factor['period'] = df_factor['date'].dt.to_period('Y')
        else:
            raise ValueError(f"不支持的时间段: {period}")
        
        # 按时间段分组计算相关性
        period_correlations = {}
        for period_id, group in df_factor.groupby('period'):
            if len(group) >= 30:  # 确保有足够的数据
                period_corr = group[factor_list].corr(method=correlation_method)
                period_correlations[str(period_id)] = period_corr
        
        # 计算相关性稳定性
        if len(period_correlations) > 1:
            stability_analysis = analyze_correlation_stability(period_correlations, factor_list)
        else:
            stability_analysis = {"message": "数据不足，无法分析稳定性"}
        
        results = {
            'period_correlations': period_correlations,
            'stability_analysis': stability_analysis,
            'period_count': len(period_correlations)
        }
        
        logger.info(f"{period}相关性分析完成，共{len(period_correlations)}个时间段")
        return results
        
    except Exception as e:
        logger.error(f"分时段相关性分析失败: {str(e)}")
        raise


def analyze_correlation_stability(
    period_correlations: Dict, 
    factor_list: List[str]
) -> Dict:
    """
    分析相关性稳定性
    
    参数:
    - period_correlations: 各时间段的相关性矩阵
    - factor_list: 因子列表
    
    返回:
    - 稳定性分析结果
    """
    try:
        stability_metrics = {}
        
        # 提取每对因子的相关性时间序列
        for i, factor1 in enumerate(factor_list):
            for j, factor2 in enumerate(factor_list):
                if i < j:  # 只分析上三角部分
                    pair_name = f"{factor1}_vs_{factor2}"
                    correlations = []
                    
                    for period, corr_matrix in period_correlations.items():
                        if factor1 in corr_matrix.columns and factor2 in corr_matrix.columns:
                            corr_value = corr_matrix.loc[factor1, factor2]
                            if not pd.isna(corr_value):
                                correlations.append(corr_value)
                    
                    if len(correlations) > 1:
                        stability_metrics[pair_name] = {
                            'mean_correlation': float(np.mean(correlations)),
                            'std_correlation': float(np.std(correlations)),
                            'correlation_range': float(max(correlations) - min(correlations)),
                            'stability_score': float(1 - np.std(correlations))  # 稳定性评分
                        }
        
        # 计算整体稳定性指标
        if stability_metrics:
            stability_scores = [metrics['stability_score'] for metrics in stability_metrics.values()]
            overall_stability = {
                'mean_stability': float(np.mean(stability_scores)),
                'median_stability': float(np.median(stability_scores)),
                'stability_std': float(np.std(stability_scores))
            }
        else:
            overall_stability = {"message": "无法计算稳定性指标"}
        
        return {
            'pair_stability': stability_metrics,
            'overall_stability': overall_stability
        }
        
    except Exception as e:
        logger.error(f"相关性稳定性分析失败: {str(e)}")
        raise


if __name__ == '__main__':
    # 测试代码
    import pandas as pd
    
    # 创建示例数据
    dates = pd.date_range('2023-01-01', '2023-12-31', freq='D')
    symbols = ['000001.SZ', '000002.SZ', '000858.SZ']
    
    # 生成示例因子数据
    data = []
    for date in dates:
        for symbol in symbols:
            data.append({
                'date': date.strftime('%Y%m%d'),
                'date': date.strftime('%Y%m%d'),
                'symbol': symbol,
                'factor1': np.random.normal(0, 1),
                'factor2': np.random.normal(0, 1),
                'factor3': np.random.normal(0, 1)
            })
    
    df_test = pd.DataFrame(data)
    
    # 运行相关性分析
    try:
        results = factor_correlation_workflow(df_test)
        print("相关性分析完成")
        print(f"因子数量: {len(results['analysis_parameters']['factor_count'])}")
        print(f"高相关性因子对数量: {len(results['high_correlation_pairs'])}")
    except Exception as e:
        print(f"测试失败: {str(e)}")
